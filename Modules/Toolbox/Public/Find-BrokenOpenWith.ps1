<#
.SYNOPSIS
Lists "Open With" and default-app registrations whose target no longer exists.

.DESCRIPTION
Read-only. Resolves each registration to an executable, COM server or packaged
app and reports the ones that don't resolve.

Scanned (each hive separately, so RegistryPath shows where to delete):
  HK{CU,LM}\Software\Classes\Applications\<exe>
  HK{CU,LM}\Software\Classes\<.ext>\OpenWithProgids   (value names = ProgIDs)
  HK{CU,LM}\Software\Classes\<.ext>\OpenWithList      (subkey names = exe names)
  HKCU\...\Explorer\FileExts\<.ext>\OpenWithProgids
  HKCU\...\Explorer\FileExts\<.ext>\OpenWithList  (a,b,c... = exe name, ProgID or packaged-app AUMID)
  HKCU\...\Explorer\FileExts\<.ext>\UserChoice, UserChoiceLatest\ProgId

ProgIDs themselves are resolved through the merged HKCR view, since that is
what Explorer uses.

Status values:
  MissingFile     command points at a path that doesn't exist
  Unresolved      bare exe name not found via Applications, App Paths or PATH
  ProgIdMissing   ProgID key doesn't exist
  ClsidMissing    DelegateExecute COM class not registered
  PackageMissing  packaged app (AUMID) not installed for this user
  NoCommand       ProgID/Application has no runnable verb
  Malformed       OpenWithList value that isn't an exe, ProgID or AUMID

.PARAMETER IncludeOk
Also emit entries that resolved, or that could not be verified.

.PARAMETER IncludeHidden
Also emit Applications\<exe> keys marked NoOpenWith (never shown in Open With).

.EXAMPLE
Find-BrokenOpenWith | Format-Table Status, Extension, Entry, Target -AutoSize

.EXAMPLE
Find-BrokenOpenWith | Export-Csv broken-openwith.csv -NoTypeInformation
#>
function Find-BrokenOpenWith {
    [CmdletBinding()]
    param([switch]$IncludeOk, [switch]$IncludeHidden)

    Set-StrictMode -Version Latest

    $HKCR = [Microsoft.Win32.Registry]::ClassesRoot
    $Hives = [ordered]@{
        HKCU = [Microsoft.Win32.Registry]::CurrentUser
        HKLM = [Microsoft.Win32.Registry]::LocalMachine
    }
    $FileExtsPath = 'Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts'
    $System32 = [Environment]::GetFolderPath('System')

    function Get-RegValue {
        param([Microsoft.Win32.RegistryKey]$Root, [string]$SubKey, [string]$Name = '')
        $k = $Root.OpenSubKey($SubKey)
        if (-not $k) { return $null }
        try { $k.GetValue($Name) } finally { $k.Dispose() }
    }

    function New-Resolution([string]$Status, [string]$Target) {
        [pscustomobject]@{ Status = $Status; Target = $Target }
    }

    function Test-File([string]$Path) {
        $Path -and (Test-Path -LiteralPath $Path -PathType Leaf)
    }

    # ShellExecute resolves bare exe names via App Paths, then the search path.
    function Resolve-BareExe([string]$Name) {
        if ([string]::IsNullOrWhiteSpace($Name)) { return $null }
        foreach ($root in $Hives.Values) {
            $p = Get-RegValue $root "Software\Microsoft\Windows\CurrentVersion\App Paths\$Name"
            if ($p) {
                $p = [Environment]::ExpandEnvironmentVariables($p).Trim('"')
                if (Test-File $p) { return $p }
            }
        }
        $cmd = Get-Command -Name $Name -CommandType Application -ErrorAction Ignore | Select-Object -First 1
        if ($cmd) { return $cmd.Source }
        $null
    }

    function Resolve-CommandLine([string]$CommandLine) {
        $cl = [Environment]::ExpandEnvironmentVariables($CommandLine).Trim()
        if (-not $cl) { return New-Resolution 'NoCommand' $null }

        if ($cl.StartsWith('"')) {
            $end = $cl.IndexOf('"', 1)
            if ($end -lt 0) { $end = $cl.Length }
            $exe = $cl.Substring(1, $end - 1)
            $rest = if ($end -lt $cl.Length) { $cl.Substring($end + 1).Trim() } else { '' }
        }
        else {
            # Unquoted paths with spaces are valid; CreateProcess tries prefixes
            # shortest-first ("C:\Program.exe", "C:\Program Files\x.exe", ...).
            $parts = $cl -split ' '
            $exe = $parts[0]
            $rest = ($parts | Select-Object -Skip 1) -join ' '
            $found = $false
            for ($i = 1; $i -le $parts.Count -and -not $found; $i++) {
                $candidate = $parts[0..($i - 1)] -join ' '
                foreach ($c in $candidate, "$candidate.exe") {
                    if (Test-File $c) {
                        $exe = $c
                        $rest = ($parts | Select-Object -Skip $i) -join ' '
                        $found = $true
                        break
                    }
                }
            }
            # No prefix exists, so the exe/argument boundary is unknown; report the
            # whole command rather than a misleading first token like "C:\Program".
            if (-not $found -and $exe -match '[\\/]') { return New-Resolution 'MissingFile' $cl }
        }

        # "%1" as the program means the file runs itself (exefile, batfile, ...).
        if ($exe -match '^%[1lL]$') { return New-Resolution 'OK' '(self)' }

        if ($exe -match '[\\/]') {
            if (-not (Test-File $exe)) { return New-Resolution 'MissingFile' $exe }
            $resolved = $exe
        }
        else {
            $resolved = Resolve-BareExe $exe
            if (-not $resolved) { return New-Resolution 'Unresolved' $exe }
        }

        # For rundll32 the real target is the DLL argument, not rundll32 itself.
        if ((Split-Path $resolved -Leaf) -eq 'rundll32.exe' -and $rest) {
            $dll = ($rest -split ',')[0].Trim().Trim('"')
            if (-not [IO.Path]::IsPathRooted($dll)) { $dll = Join-Path $System32 $dll }
            if (-not (Test-File $dll)) { return New-Resolution 'MissingFile' $dll }
            return New-Resolution 'OK' $dll
        }
        New-Resolution 'OK' $resolved
    }

    function Resolve-Clsid([string]$Clsid) {
        foreach ($server in 'LocalServer32', 'InprocServer32') {
            $k = $HKCR.OpenSubKey("CLSID\$Clsid\$server")
            if (-not $k) { continue }
            try { $path = $k.GetValue('') } finally { $k.Dispose() }
            if (-not $path) { return New-Resolution 'NoCommand' "CLSID $Clsid ($server has no path)" }
            $r = Resolve-CommandLine $path
            # Inproc servers are often registered by bare DLL name relative to System32.
            if ($r.Status -eq 'Unresolved') {
                $p = Join-Path $System32 $r.Target
                if (Test-File $p) { return New-Resolution 'OK' $p }
            }
            return $r
        }
        New-Resolution 'ClsidMissing' "CLSID $Clsid"
    }

    # Get-AppxPackage only loads in PowerShell 7 on some builds; fall back to the
    # Windows PowerShell compatibility session, then give up and mark as Unverified.
    # Result lives in $script:PackageFamilies: a HashSet, or $false if unavailable.
    # (Not returned, because PowerShell would unroll the set into an array.)
    $script:PackageFamilies = $null
    function Initialize-PackageFamilies {
        if ($null -ne $script:PackageFamilies) { return }
        $set = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $pkgs = try { Get-AppxPackage -ErrorAction Stop } catch {
            try {
                Import-Module Appx -UseWindowsPowerShell -WarningAction Ignore -ErrorAction Stop
                Get-AppxPackage -ErrorAction Stop
            }
            catch {
                Write-Warning "Get-AppxPackage unavailable; packaged-app entries will be reported as Unverified. $_"
                $null
            }
        }
        if ($null -eq $pkgs) { $script:PackageFamilies = $false; return }
        foreach ($p in $pkgs) { [void]$set.Add($p.PackageFamilyName) }
        $script:PackageFamilies = $set
    }

    # Packaged-app AUMIDs have the form <PackageFamilyName>!<AppId>.
    function Resolve-Aumid([string]$Aumid) {
        Initialize-PackageFamilies
        if ($script:PackageFamilies -is [bool]) { return New-Resolution 'Unverified' $Aumid }
        $family = ($Aumid -split '!')[0]
        if ($script:PackageFamilies.Contains($family)) { return New-Resolution 'OK' $Aumid }
        New-Resolution 'PackageMissing' $Aumid
    }

    # Resolves a ProgID or Applications\<exe> key to whatever its default verb runs.
    function Resolve-ShellKey([Microsoft.Win32.RegistryKey]$Key) {
        # Win32 apps also set AppUserModelID (e.g. "MSEdge", "Brave") for taskbar
        # grouping; only a "Family!App" value identifies a packaged app.
        $aumid = Get-RegValue $Key 'Application' 'AppUserModelID'
        if ($aumid -and $aumid.Contains('!')) { return Resolve-Aumid $aumid }

        $shell = $Key.OpenSubKey('shell')
        if (-not $shell) { return New-Resolution 'NoCommand' $null }
        try {
            $verbs = $shell.GetSubKeyNames()
            if (-not $verbs) { return New-Resolution 'NoCommand' $null }
            # shell's default value may name the default verb, or an ordered comma list.
            $preferred = @(([string]$shell.GetValue('')) -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) + 'open'
            $verb = $preferred | Where-Object { $_ -in $verbs } | Select-Object -First 1
            if (-not $verb) { $verb = $verbs[0] }

            $cmdKey = $shell.OpenSubKey("$verb\command")
            if (-not $cmdKey) { return New-Resolution 'NoCommand' "shell\$verb" }
            try {
                $cmd = $cmdKey.GetValue('')
                $delegate = $cmdKey.GetValue('DelegateExecute')
            }
            finally { $cmdKey.Dispose() }

            if ($cmd) { return Resolve-CommandLine $cmd }
            if ($delegate) { return Resolve-Clsid $delegate }
            New-Resolution 'NoCommand' "shell\$verb\command"
        }
        finally { $shell.Dispose() }
    }

    # Applications\<exe> without a shell verb is still launchable by exe name.
    function Resolve-Application([string]$ExeName, [Microsoft.Win32.RegistryKey]$Root = $HKCR, [string]$Prefix = '') {
        $k = $Root.OpenSubKey("${Prefix}Applications\$ExeName")
        if ($k) {
            try {
                $r = Resolve-ShellKey $k
                if ($r.Status -ne 'NoCommand') { return $r }
            }
            finally { $k.Dispose() }
        }
        $p = Resolve-BareExe $ExeName
        if ($p) { New-Resolution 'OK' $p } else { New-Resolution 'Unresolved' $ExeName }
    }

    # FileExts\OpenWithList values hold exe names on older Windows; current builds
    # also write packaged-app AUMIDs and ProgIDs (incl. Microsoft.AutoGenerated.{GUID}).
    function Resolve-OpenWithListEntry([string]$Name) {
        if ($Name.Contains('!')) { return Resolve-Aumid $Name }
        if ($Name -match '\.exe$' -or $HKCR.OpenSubKey("Applications\$Name")) { return Resolve-Application $Name }
        $k = $HKCR.OpenSubKey($Name)
        if ($k) { $k.Dispose(); return Resolve-ProgId $Name }
        if (-not $Name.Contains('.')) { return New-Resolution 'Malformed' $Name }
        New-Resolution 'ProgIdMissing' $Name
    }

    $ProgIdCache = @{}
    function Resolve-ProgId([string]$ProgId) {
        if ($ProgIdCache.ContainsKey($ProgId)) { return $ProgIdCache[$ProgId] }
        $r = if ($ProgId -match '^Applications\\(.+)$') {
            Resolve-Application $Matches[1]
        }
        else {
            $k = $HKCR.OpenSubKey($ProgId)
            if (-not $k) { New-Resolution 'ProgIdMissing' $null }
            else { try { Resolve-ShellKey $k } finally { $k.Dispose() } }
        }
        $ProgIdCache[$ProgId] = $r
        $r
    }

    function Out-Result($Resolution, [string]$Source, [string]$Extension, [string]$Entry, [string]$RegistryPath) {
        if (-not $IncludeOk -and $Resolution.Status -in 'OK', 'Unverified') { return }
        [pscustomobject]@{
            Status       = $Resolution.Status
            Extension    = $Extension
            Entry        = $Entry
            Target       = $Resolution.Target
            Source       = $Source
            RegistryPath = $RegistryPath
        }
    }

    foreach ($hiveName in $Hives.Keys) {
        $root = $Hives[$hiveName]
        $classes = $root.OpenSubKey('Software\Classes')
        if (-not $classes) { continue }
        try {
            # Every Applications\<exe> key is offered in the Open With dialog unless it has NoOpenWith.
            $apps = $classes.OpenSubKey('Applications')
            if ($apps) {
                foreach ($exe in $apps.GetSubKeyNames()) {
                    if (-not $IncludeHidden) {
                        $appKey = $apps.OpenSubKey($exe)
                        $hidden = $appKey -and ($appKey.GetValueNames() -contains 'NoOpenWith')
                        if ($appKey) { $appKey.Dispose() }
                        if ($hidden) { continue }
                    }
                    $r = Resolve-Application $exe $root 'Software\Classes\'
                    Out-Result $r 'Applications' '' $exe "$hiveName\Software\Classes\Applications\$exe"
                }
                $apps.Dispose()
            }

            foreach ($ext in $classes.GetSubKeyNames() | Where-Object { $_.StartsWith('.') }) {
                $base = "$hiveName\Software\Classes\$ext"

                $k = $classes.OpenSubKey("$ext\OpenWithProgids")
                if ($k) {
                    foreach ($progId in $k.GetValueNames() | Where-Object { $_ }) {
                        Out-Result (Resolve-ProgId $progId) 'Classes OpenWithProgids' $ext $progId "$base\OpenWithProgids"
                    }
                    $k.Dispose()
                }

                $k = $classes.OpenSubKey("$ext\OpenWithList")
                if ($k) {
                    foreach ($exe in $k.GetSubKeyNames()) {
                        Out-Result (Resolve-Application $exe) 'Classes OpenWithList' $ext $exe "$base\OpenWithList\$exe"
                    }
                    $k.Dispose()
                }
            }
        }
        finally { $classes.Dispose() }
    }

    $fileExts = $Hives.HKCU.OpenSubKey($FileExtsPath)
    if ($fileExts) {
        try {
            foreach ($ext in $fileExts.GetSubKeyNames()) {
                $base = "HKCU\$FileExtsPath\$ext"

                $k = $fileExts.OpenSubKey("$ext\OpenWithList")
                if ($k) {
                    foreach ($name in $k.GetValueNames() | Where-Object { $_ -and $_ -ne 'MRUList' }) {
                        $entry = [string]$k.GetValue($name)
                        if ($entry) {
                            Out-Result (Resolve-OpenWithListEntry $entry) 'FileExts OpenWithList' $ext $entry "$base\OpenWithList [$name]"
                        }
                    }
                    $k.Dispose()
                }

                $k = $fileExts.OpenSubKey("$ext\OpenWithProgids")
                if ($k) {
                    foreach ($progId in $k.GetValueNames() | Where-Object { $_ }) {
                        Out-Result (Resolve-ProgId $progId) 'FileExts OpenWithProgids' $ext $progId "$base\OpenWithProgids"
                    }
                    $k.Dispose()
                }

                # UserChoiceLatest (newer Windows 11 builds) stores the ProgId one level deeper.
                foreach ($sub in 'UserChoice', 'UserChoiceLatest\ProgId') {
                    $progId = Get-RegValue $fileExts "$ext\$sub" 'ProgId'
                    if ($progId) {
                        Out-Result (Resolve-ProgId $progId) "FileExts $($sub.Split('\')[0])" $ext $progId "$base\$sub"
                    }
                }
            }
        }
        finally { $fileExts.Dispose() }
    }
}
