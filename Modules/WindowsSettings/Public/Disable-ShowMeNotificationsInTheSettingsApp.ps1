<#
.SYNOPSIS
Disables notifications in the Settings app.

.DESCRIPTION
This function modifies the registry to prevent Windows from showing notifications in the Settings app.

.EXAMPLE
Disable-ShowMeNotificationsInTheSettingsApp

.NOTES
Requires administrative privileges. Changes will take effect after a restart or user logoff.
https://www.elevenforum.com/t/enable-or-disable-show-notifications-in-settings-app-in-windows-11.25835/
#>
function Disable-ShowMeNotificationsInTheSettingsApp {
    $registryPaths = @(
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications'
    )

    $properties = @{
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'              = @{
            'SubscribedContent-310093Enabled' = 0
        }
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\SystemSettings\AccountNotifications' = @{
            'EnableAccountNotifications' = 0
        }
    }

    foreach ($registryPath in $registryPaths) {
        if (-not (Test-Path $registryPath)) {
            New-Item -Path $registryPath -Force | Out-Null
        }
        foreach ($name in $properties[$registryPath].Keys) {
            Set-ItemProperty -Path $registryPath -Name $name -Value $properties[$registryPath][$name] -Type DWord
        }
    }
}
