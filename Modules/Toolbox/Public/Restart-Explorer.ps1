<#
.SYNOPSIS
Kills and restarts Windows Explorer (taskbar, Start menu and desktop).

.EXAMPLE
Restart-Explorer
#>
function Restart-Explorer {
    [CmdletBinding()]
    param ()

    cmd.exe /c "taskkill.exe /f /im explorer.exe && start explorer.exe"
}
