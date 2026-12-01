<#
.SYNOPSIS
Disables location-based content by preventing websites from accessing the user's language list.

.DESCRIPTION
This function modifies the registry to disable location-based content by preventing websites from accessing the user's language list.

.EXAMPLE
Disable location-based content:
Disable-LetWebsitesShowMeLocallyRelevantContentByUsingByAccessingMyLanguageList

.NOTES
Requires administrative privileges. Changes will take effect after a restart or user logoff.
https://www.elevenforum.com/t/enable-or-disable-website-access-to-language-list-in-windows-11.3733/
#>
function Disable-LetWebsitesShowMeLocallyRelevantContentByUsingByAccessingMyLanguageList {
    $registryPath = 'HKCU:\Control Panel\International\User Profile'
    $propertyName = 'HttpAcceptLanguageOptOut'
    $propertyValue = 1

    if (-not (Test-Path $registryPath)) {
        New-Item -Path $registryPath -Force | Out-Null
    }

    Set-ItemProperty -Path $registryPath -Name $propertyName -Value $propertyValue -Type DWord
}
