<#
.SYNOPSIS
Disables personalized ads by turning off the advertising ID.

.DESCRIPTION
This function modifies the registry to disable personalized ads by turning off the advertising ID for the user.

.EXAMPLE
Disable-LetAppsShowMePersonalizedAdsByUsingMyAdvertisingID

.NOTES
Requires administrative privileges. Changes will take effect after a restart or user logoff.
https://www.elevenforum.com/t/enable-or-disable-advertising-id-for-personalized-ads-in-apps-in-windows-11.3730/
#>
function Disable-LetAppsShowMePersonalizedAdsByUsingMyAdvertisingID {
    $registryPath = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo'
    $propertyName = 'Enabled'
    $propertyValue = 0

    if (-not (Test-Path $registryPath)) {
        New-Item -Path $registryPath -Force | Out-Null
    }

    Set-ItemProperty -Path $registryPath -Name $propertyName -Value $propertyValue -Type DWord
}
