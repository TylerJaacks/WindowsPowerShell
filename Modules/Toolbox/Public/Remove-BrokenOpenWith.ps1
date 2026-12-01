<#
.SYNOPSIS
Deletes Open With registrations whose target .exe does not exist.

.DESCRIPTION
Runs Find-BrokenOpenWith and acts only on MissingFile rows whose target is
an .exe path that is re-checked as absent. Every affected key is exported to a
.reg file before anything is changed; a key whose export fails is left alone.

What is deleted, per source:
  Applications              the Applications\<exe> key
  Classes OpenWithList      the OpenWithList\<exe> subkey
  *OpenWithProgids          the ProgID value under OpenWithProgids
  FileExts OpenWithList     the letter value, and its letter in MRUList

Never touched: Unresolved, ProgIdMissing, NoCommand, PackageMissing, Malformed,
missing DLLs, and UserChoice/UserChoiceLatest (hash-protected; reset those in
Settings > Default apps). Targets on a drive that isn't currently present are
skipped unless -IncludeOfflineDrives.

HKLM entries need an elevated session and are skipped otherwise. When elevated,
HKCU is the elevating account's hive, so run from your own account.

.PARAMETER RemoveProgIdKeys
Also delete the ProgID keys that point at the missing .exe, not only the
OpenWithProgids/OpenWithList references to them.

.EXAMPLE
Remove-BrokenOpenWith -WhatIf

.EXAMPLE
Remove-BrokenOpenWith -RemoveProgIdKeys

.NOTES
Restore everything from a run:
  Get-ChildItem <BackupDir>\*.reg | ForEach-Object { reg import $_.FullName }
#>
function Remove-BrokenOpenWith {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [string]$BackupDir = (Join-Path (Get-Location -PSProvider FileSystem).Path "OpenWithBackup-$(Get-Date -Format yyyyMMdd-HHmmss)"),
        [switch]$IncludeOfflineDrives,
        [switch]$RemoveProgIdKeys
    )

    Set-StrictMode -Version Latest

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    $Roots = @{
        HKCU = [Microsoft.Win32.Registry]::CurrentUser
        HKLM = [Microsoft.Win32.Registry]::LocalMachine
    }

    # Target is either an exe path or, when no prefix of an unquoted command exists,
    # the whole command line; take everything up to the first ".exe".
    function Get-ExePath([string]$Target) {
        if ($Target -match '^"?(?<p>(?:[A-Za-z]:|\\\\)[^"]*?\.exe)(?="|\s|$)') { return $Matches.p }
        $null
    }

    # The finder resolves ProgIDs through merged HKCR, so the stale copy may live in
    # only one hive; delete a hive's ProgID key only if its own commands use the exe.
    function Test-KeyReferencesExe([Microsoft.Win32.RegistryKey]$Root, [string]$Key, [string]$Exe) {
        $shell = $Root.OpenSubKey("$Key\shell")
        if (-not $shell) { return $false }
        try {
            foreach ($verb in $shell.GetSubKeyNames()) {
                $cmdKey = $shell.OpenSubKey("$verb\command")
                if (-not $cmdKey) { continue }
                try { $cmd = [string]$cmdKey.GetValue('') } finally { $cmdKey.Dispose() }
                if ($cmd.IndexOf($Exe, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
            }
            $false
        }
        finally { $shell.Dispose() }
    }

    function New-Action([string]$Action, [string]$Hive, [string]$Key, [string]$Value, $Row, [string]$Exe) {
        [pscustomobject]@{
            Action = $Action; Hive = $Hive; Key = $Key; Value = $Value
            Extension = $Row.Extension; Entry = $Row.Entry; Source = $Row.Source; Exe = $Exe
        }
    }

    Write-Host 'Scanning...'
    $rows = Find-BrokenOpenWith | Where-Object Status -eq 'MissingFile'

    $skipped = [ordered]@{ NotExe = 0; ExeExists = 0; DriveOffline = 0; UserChoice = 0; HklmNotAdmin = 0 }
    $progIds = @{}   # ProgID -> exe, for -RemoveProgIdKeys

    $plan = foreach ($r in $rows) {
        $exe = Get-ExePath $r.Target
        if (-not $exe) { $skipped['NotExe']++; continue }
        if (Test-Path -LiteralPath $exe) { $skipped['ExeExists']++; continue }
        if (-not $IncludeOfflineDrives -and -not (Test-Path -LiteralPath ([IO.Path]::GetPathRoot($exe)))) {
            $skipped['DriveOffline']++; continue
        }
        if ($r.Source -like 'FileExts UserChoice*') { $skipped['UserChoice']++; continue }

        $hive, $key = $r.RegistryPath -split '\\', 2
        if ($hive -eq 'HKLM' -and -not $isAdmin) { $skipped['HklmNotAdmin']++; continue }

        if ($r.Source -in 'Applications', 'Classes OpenWithList') {
            New-Action 'DeleteKey' $hive $key $null $r $exe
        }
        elseif ($r.Source -like '*OpenWithProgids') {
            New-Action 'DeleteValue' $hive $key $r.Entry $r $exe
            $progIds[$r.Entry] = $exe
        }
        elseif ($r.Source -eq 'FileExts OpenWithList' -and $key -match '^(?<k>.+) \[(?<v>[^\]]+)\]$') {
            New-Action 'DeleteMruValue' $hive $Matches.k $Matches.v $r $exe
            if ($r.Entry -notmatch '\.exe$') { $progIds[$r.Entry] = $exe }
        }
    }
    $plan = @($plan)

    if ($RemoveProgIdKeys) {
        foreach ($progId in $progIds.Keys) {
            foreach ($hive in 'HKCU', 'HKLM') {
                if ($hive -eq 'HKLM' -and -not $isAdmin) { continue }
                $key = "Software\Classes\$progId"
                if (Test-KeyReferencesExe $Roots[$hive] $key $progIds[$progId]) {
                    $plan +=New-Action 'DeleteKey' $hive $key $null ([pscustomobject]@{ Extension = ''; Entry = $progId; Source = 'ProgID key' }) $progIds[$progId]
                }
            }
        }
    }

    $skipped.GetEnumerator() | Where-Object Value | ForEach-Object { Write-Host ("Skipped {0,5}  {1}" -f $_.Value, $_.Key) }
    if ($skipped.HklmNotAdmin) { Write-Warning "$($skipped.HklmNotAdmin) HKLM entries skipped; rerun elevated to include them." }
    if (-not $plan) { Write-Host 'Nothing to delete.'; return }

    $plan | Sort-Object Hive, Key, Value |
        Format-Table Action, Hive, Key, Value, Exe -AutoSize -Wrap | Out-Host

    $groups = $plan | Group-Object { "$($_.Hive)\$($_.Key)" }

    $backedUp = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    if (-not $WhatIfPreference) {
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        $plan | Export-Csv (Join-Path $BackupDir 'plan.csv') -NoTypeInformation
        $n = 0
        foreach ($g in $groups) {
            $n++
            $file = Join-Path $BackupDir ('{0:D4}.reg' -f $n)
            & reg.exe export $g.Name $file /y *> $null
            if ($LASTEXITCODE -eq 0) { [void]$backedUp.Add($g.Name) }
            else { Write-Warning "Backup failed, leaving untouched: $($g.Name)" }
        }
        Write-Host "Backups: $BackupDir"
    }

    $done = 0; $failed = 0
    foreach ($g in $groups) {
        if (-not $WhatIfPreference -and -not $backedUp.Contains($g.Name)) { continue }
        $first = $g.Group[0]
        $root = $Roots[$first.Hive]
        try {
            $keyItems = @($g.Group | Where-Object Action -eq 'DeleteKey')
            if ($keyItems) {
                if ($PSCmdlet.ShouldProcess($g.Name, 'Delete key')) {
                    $root.DeleteSubKeyTree($first.Key, $false)
                    $done++
                }
                continue
            }

            $valueItems = @($g.Group | Where-Object Action -in 'DeleteValue', 'DeleteMruValue')
            $k = $root.OpenSubKey($first.Key, [bool](-not $WhatIfPreference))
            if (-not $k) { continue }
            try {
                $removed = @()
                foreach ($item in $valueItems) {
                    if ($PSCmdlet.ShouldProcess("$($g.Name) [$($item.Value)]", 'Delete value')) {
                        $k.DeleteValue($item.Value, $false)
                        if ($item.Action -eq 'DeleteMruValue') { $removed += $item.Value }
                        $done++
                    }
                }
                # MRUList is a string of value-name letters in most-recent-first order;
                # leaving a deleted letter in it would reference a value that no longer exists.
                if ($removed) {
                    $mru = [string]$k.GetValue('MRUList')
                    $newMru = -join ($mru.ToCharArray() | Where-Object { [string]$_ -notin $removed })
                    $k.SetValue('MRUList', $newMru, [Microsoft.Win32.RegistryValueKind]::String)
                }
            }
            finally { $k.Dispose() }
        }
        catch {
            $failed++
            Write-Warning "Failed on $($g.Name): $($_.Exception.Message)"
        }
    }

    if (-not $WhatIfPreference) {
        Write-Host "Deleted $done item(s); $failed key(s) failed."
        Write-Host "Restore: Get-ChildItem '$BackupDir\*.reg' | ForEach-Object { reg import `$_.FullName }"
    }
}
