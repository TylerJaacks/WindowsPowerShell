<#
.SYNOPSIS
Deletes empty folders recursively.

.DESCRIPTION
Walks every folder under -Path, deepest first, and deletes the ones that are
empty. Because children are handled before their parents, a folder that only
contained empty folders is deleted too. Hidden and system files count as
content, so folders holding only those are kept.

.PARAMETER Path
The folder to clean. Defaults to the current location. The folder itself is
never deleted.

.EXAMPLE
Remove-EmptyFolders -Path D:\Downloads -WhatIf
#>
function Remove-EmptyFolders {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [string]$Path = (Get-Location -PSProvider FileSystem).Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        Write-Error "The path '$Path' does not exist."
        return
    }

    # Deepest first, so a parent is checked only after its empty children are gone.
    $folders = Get-ChildItem -LiteralPath $Path -Directory -Recurse -Force |
        Sort-Object { $_.FullName.Split('\').Count } -Descending

    foreach ($folder in $folders) {
        if (Get-ChildItem -LiteralPath $folder.FullName -Force -ErrorAction SilentlyContinue | Select-Object -First 1) {
            continue
        }
        if ($PSCmdlet.ShouldProcess($folder.FullName, 'Delete empty folder')) {
            try {
                Remove-Item -LiteralPath $folder.FullName -Force -ErrorAction Stop
                Write-Output "Deleted empty folder: $($folder.FullName)"
            } catch {
                Write-Error "Failed to delete folder: $($folder.FullName). Error: $_"
            }
        }
    }
}
