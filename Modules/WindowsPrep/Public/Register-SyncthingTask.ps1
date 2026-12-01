<#
.SYNOPSIS
Registers a scheduled task that starts Syncthing at boot.

.DESCRIPTION
Creates (or replaces) a scheduled task that runs syncthing.exe as SYSTEM at
startup, with no browser, and restarts it up to 3 times if it exits.

.PARAMETER Path
Path to syncthing.exe.

.PARAMETER TaskName
Name of the scheduled task.

.EXAMPLE
Register-SyncthingTask

.NOTES
Requires an elevated session.
#>
function Register-SyncthingTask {
    [CmdletBinding()]
    param (
        [string]$Path = 'D:\Documents\Apps & Tools\Syncthing\syncthing.exe',
        [string]$TaskName = 'Syncthing'
    )

    $action = New-ScheduledTaskAction `
        -Execute $Path `
        -Argument "-no-browser -no-restart"

    $trigger = New-ScheduledTaskTrigger -AtStartup

    $principal = New-ScheduledTaskPrincipal `
        -UserId "SYSTEM" `
        -LogonType ServiceAccount `
        -RunLevel Highest

    $settings = New-ScheduledTaskSettingsSet `
        -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries `
        -StartWhenAvailable `
        -RestartCount 3 `
        -RestartInterval (New-TimeSpan -Minutes 1)

    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal `
        -Settings $settings `
        -Force
}
