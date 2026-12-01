<#
.SYNOPSIS
Disables suggested content in the Settings app.

.DESCRIPTION
This function modifies the registry to prevent Windows from showing suggested content in the Settings app.

.EXAMPLE
Disable-ShowMeSuggestedContentInTheSettingsApp

.NOTES
Requires administrative privileges. Changes will take effect after a restart or user logoff.
https://www.elevenforum.com/t/enable-or-disable-suggested-content-in-settings-in-windows-11.3791/
#>
function Disable-ShowMeSuggestedContentInTheSettingsApp {
    $registryPath = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    $properties = @{
        'SubscribedContent-338393Enabled' = 0
        'SubscribedContent-353694Enabled' = 0
        'SubscribedContent-353696Enabled' = 0
    }

    if (-not (Test-Path $registryPath)) {
        New-Item -Path $registryPath -Force | Out-Null
    }

    foreach ($name in $properties.Keys) {
        Set-ItemProperty -Path $registryPath -Name $name -Value $properties[$name] -Type DWord
    }
}
