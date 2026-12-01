<#
.SYNOPSIS
Removes Xbox and Minecraft credentials from Credential Manager.

.DESCRIPTION
Deletes every stored credential whose target contains 'XblGrts|' (Xbox Live)
or 'MCLMS|' (Minecraft). Useful when the Xbox app or a game is stuck signed in
to the wrong account.

.EXAMPLE
Remove-XboxCredentials
#>
function Remove-XboxCredentials {
    [CmdletBinding()]
    param ()

    $targets = (cmdkey /list) -match '(XblGrts|MCLMS)\|' -replace '.*Target: ', ''

    foreach ($target in $targets) {
        cmdkey /delete:$target | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Output "Removed: $target"
        } else {
            Write-Error "Failed to remove: $target"
        }
    }
}
