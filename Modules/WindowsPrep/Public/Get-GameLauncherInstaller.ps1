# Uri: opened in the default browser (a direct download or the download page).
# File: wildcard for the installer name the browser saves to Downloads.
$script:GameLaunchers = [ordered]@{
    AmazonGames         = @{ Uri = 'https://download.amazongames.com/AmazonGamesSetup.exe'; File = 'AmazonGamesSetup*.exe' }
    BattleNet           = @{ Uri = 'https://www.battle.net/download/getInstallerForGame?os=win&locale=enUS&version=LIVE&gameProgram=BATTLENET_APP'; File = 'Battle.net-Setup*.exe' }
    BlueStacks          = @{ Uri = 'https://www.bluestacks.com/download.html'; File = 'BlueStacks*.exe' }
    EA                  = @{ Uri = 'https://origin-a.akamaihd.net/EA-Desktop-Client-Download/installer-releases/EADesktopInstaller.exe'; File = 'EA*Installer*.exe' }
    EpicGames           = @{ Uri = 'https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncherInstaller.msi'; File = 'Epic*Installer*.msi' }
    EscapeFromTarkov    = @{ Uri = 'https://prod.escapefromtarkov.com/launcher/download'; File = 'BsgLauncher*.exe' }
    GameLoop            = @{ Uri = 'https://www.gameloop.com/'; File = 'GLP_installer*.exe' }
    GOGGalaxy           = @{ Uri = 'https://webinstallers.gog-statics.com/download/GOG_Galaxy_2.0.exe?payload=2oaYCsoLotJS2XddaL3r1vPuq4xH4BHr39iDMEOyfn-73pOa5K_XZzqdcwxZmgJsszH0PoqRG24HlVO0mzqQWQ7yYz42aUuh0tKhSba4BdryCvpXJ4uuVgSMbaLSH-CXB6_4xD0q6NdheCXTmquUYH9qKvMFp8Ov2XCoiaOk2WoLdyRAx0KRRK1ZwDptsPledKduI5MItbNLldBeGc51XGzWRT9sIL3zgxcOGdgrtNH8kohfGz3h1fWKbrPWqWbq7OIsuUkryapr73sGQu7GdaudjHhf4kouIiOowXXZfAH-ftLeZBX7PVxvMXR0YzsQStzuDqV5YaSlwHnJdnWHz6AYM9imEvFZViDfiq8Nyn7KHwXRbID9sJM28ft1lL52yRN0GTxEvg7iQU7YgUC_fsbrAybgBjghVCXDCsX7-nSYJA4akSexw0XWdlAeE71lc5s4BREqMMm23PNao9Aw_AbnOU3iyZoiqvMw0GK_CYbMIwUOrk2SmWPMrUJz68CRLQGeRgg7QVAFAS3MCeeL2jhsB5sII-rNbIyTFb3_c-_YsuldBunZ9qpLazeq15X65MHazzXT9bZwlbpa_Ow5GoYftiE3m4qWMVB3BXNFsz5lUxS4LeGkxWGJXaRjQr156hRygQPlsc9eD-lKo8oEkJSAksqC6eRrG_eomCU-_JCjFEWG6tWWsAQhq9zFAhWXUph2o9sYt8Kb575yFnV8bEDjdQr3UxfBdDumDLrAkKoOtcNs7rN0baU9fwaMBcGMojFW5gwR'; File = 'GOG_Galaxy*.exe' }
    HeroicGamesLauncher = @{ Uri = 'https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/releases/'; File = 'Heroic*.exe' }
    Humble              = @{ Uri = 'https://www.humblebundle.com/membership/collection'; File = 'Humble-App-Setup*.exe' }
    ItchIo              = @{ Uri = 'https://itch.io/app'; File = 'itch-setup*.exe' }
    LaunchBox           = @{ Uri = 'https://www.launchbox-app.com/download'; File = 'LaunchBox*.exe' }
    MinecraftLauncher   = @{ Uri = 'https://launcher.mojang.com/download/MinecraftInstaller.msi'; File = 'MinecraftInstaller*' }
    Roblox              = @{ Uri = 'https://setup.rbxcdn.com/RobloxPlayerLauncher.exe'; File = 'RobloxPlayerLauncher*.exe' }
    StarCitizen         = @{ Uri = 'https://robertsspaceindustries.com/download'; File = 'RSI-Setup*.exe' }
    Steam               = @{ Uri = 'https://cdn.cloudflare.steamstatic.com/client/installer/SteamSetup.exe'; File = 'SteamSetup*.exe' }
    Ubisoft             = @{ Uri = 'https://ubistatic3-a.akamaihd.net/orbit/launcher_installer/UbisoftConnectInstaller.exe'; File = 'UbisoftConnectInstaller*.exe' }
    Xbox                = @{ Uri = 'https://aka.ms/XboxInstaller'; File = 'XboxInstaller*.exe' }
}

<#
.SYNOPSIS
Downloads game launcher installers through the default browser.

.DESCRIPTION
Opens each launcher's download link in the browser, then waits for its
installer to appear in -Destination before moving on to the next one. Some
links are download pages, so you may need to click the download button.
Installers already in -Destination from before the run are ignored.

With no -Name or -All, shows a numbered list to pick from.

.PARAMETER Name
One or more launchers to download. Tab-completes.

.PARAMETER All
Download every launcher.

.PARAMETER Destination
Folder the browser saves downloads to. Defaults to your Downloads folder.

.PARAMETER TimeoutSeconds
How long to wait for each installer before giving up on it.

.EXAMPLE
Get-GameLauncherInstaller -Name Steam, EpicGames, GOGGalaxy

.EXAMPLE
Get-GameLauncherInstaller -All | ForEach-Object { Start-Process $_.FullName -Wait }
Downloads everything, then runs each installer in turn.
#>
function Get-GameLauncherInstaller {
    [CmdletBinding(DefaultParameterSetName = 'Name')]
    [OutputType([System.IO.FileInfo])]
    param (
        [Parameter(ParameterSetName = 'Name', Position = 0)]
        [ValidateSet('AmazonGames', 'BattleNet', 'BlueStacks', 'EA', 'EpicGames', 'EscapeFromTarkov', 'GameLoop',
            'GOGGalaxy', 'HeroicGamesLauncher', 'Humble', 'ItchIo', 'LaunchBox', 'MinecraftLauncher', 'Roblox',
            'StarCitizen', 'Steam', 'Ubisoft', 'Xbox')]
        [string[]]$Name,

        [Parameter(ParameterSetName = 'All', Mandatory)]
        [switch]$All,

        [string]$Destination = (Get-DownloadsFolder),

        [int]$TimeoutSeconds = 600
    )

    if ($All) {
        $Name = @($script:GameLaunchers.Keys)
    }
    elseif (-not $Name) {
        $keys = @($script:GameLaunchers.Keys)
        for ($i = 0; $i -lt $keys.Count; $i++) {
            Write-Host ('{0,3}. {1}' -f ($i + 1), $keys[$i])
        }
        $choice = Read-Host "`nLaunchers to download (e.g. 1,5,16 or 'all')"
        $Name = if ($choice.Trim() -eq 'all') {
            $keys
        } else {
            foreach ($n in $choice -split '[,\s]+' | Where-Object { $_ }) {
                if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $keys.Count) { $keys[[int]$n - 1] }
                else { Write-Warning "Ignoring '$n'." }
            }
        }
        if (-not $Name) { return }
    }

    foreach ($launcher in $Name) {
        $entry = $script:GameLaunchers[$launcher]
        $started = Get-Date

        Write-Host "${launcher}: opening $($entry.Uri)"
        Start-Process $entry.Uri

        Write-Host "${launcher}: waiting for $($entry.File) in $Destination..."
        $file = $null
        while (-not $file -and ((Get-Date) - $started).TotalSeconds -lt $TimeoutSeconds) {
            Start-Sleep -Seconds 1
            $file = Get-ChildItem -LiteralPath $Destination -Filter $entry.File -File -ErrorAction SilentlyContinue |
                Where-Object LastWriteTime -ge $started.AddSeconds(-5) |
                Select-Object -First 1
        }

        if ($file) {
            Write-Host "${launcher}: downloaded $($file.Name)"
            $file
        } else {
            Write-Warning "${launcher}: no $($entry.File) appeared within $TimeoutSeconds seconds; skipping."
        }
    }
}
