<#
.SYNOPSIS
Disables Windows from improving Start and search results by tracking app launches.

.DESCRIPTION
This function modifies the registry to prevent Windows from tracking app launches for the purpose of improving Start and search results.

.EXAMPLE
Disable-LetWindowsImproveStartAndSearchResultsByTrackingAppLaunches

.NOTES
Requires administrative privileges. Changes will take effect after a restart or user logoff.
https://www.elevenforum.com/t/enable-or-disable-app-launch-tracking-in-windows-11.3727/
#>
function Disable-LetWindowsImproveStartAndSearchResultsByTrackingAppLaunches {
    $registryPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    $propertyName = 'Start_TrackProgs'
    $propertyValue = 0

    if (-not (Test-Path $registryPath)) {
        New-Item -Path $registryPath -Force | Out-Null
    }

    Set-ItemProperty -Path $registryPath -Name $propertyName -Value $propertyValue -Type DWord
}
