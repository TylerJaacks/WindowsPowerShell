# The Downloads known folder can be relocated (e.g. to D:\Downloads), so read
# where it actually is instead of assuming $HOME\Downloads.
function Get-DownloadsFolder {
    $path = Get-ItemPropertyValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' `
        -Name '{374DE290-123F-4565-9164-39C4925E467B}' -ErrorAction SilentlyContinue
    if ($path) { [Environment]::ExpandEnvironmentVariables($path) } else { Join-Path $HOME 'Downloads' }
}
