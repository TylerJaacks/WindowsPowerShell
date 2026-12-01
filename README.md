# PowerShell Profile

My PowerShell 7 profile and personal modules. This folder is symlinked as
`Documents\PowerShell`, so the profile loads automatically and every command
in `Modules\` autoloads on first use — no `Import-Module` needed.

```powershell
New-Item -ItemType SymbolicLink -Path "$([Environment]::GetFolderPath('MyDocuments'))\PowerShell" -Target <path-to-this-repo>
```

## Layout

```
Microsoft.PowerShell_profile.ps1    prompt (oh-my-posh)
Modules\
  <Module>\
    <Module>.psd1                   manifest: version, FunctionsToExport
    <Module>.psm1                   loader (same in every module)
    Public\<Verb-Noun>.ps1          one exported function per file
    Private\<Verb-Noun>.ps1         internal helpers
```

## Commands

Run `Get-Help <command> -Full` for details, or `Get-Command -Module <Module>`.

| Module | Command | What it does |
| --- | --- | --- |
| Toolbox | `Find-BrokenOpenWith` | Lists Open With / default-app registrations whose target is gone |
| Toolbox | `Remove-BrokenOpenWith` | Deletes those whose .exe is missing (backs up to .reg first; supports `-WhatIf`) |
| Toolbox | `Remove-EmptyFolders` | Deletes empty folders recursively (supports `-WhatIf`) |
| Toolbox | `Remove-XboxCredentials` | Clears Xbox Live / Minecraft credentials from Credential Manager |
| Toolbox | `Restart-Explorer` | Restarts explorer.exe |
| WindowsPrep | `Get-GameLauncherInstaller` | Downloads game launcher installers (Steam, Epic, GOG, ...) |
| WindowsPrep | `Register-SyncthingTask` | Scheduled task to start Syncthing at boot (elevated) |
| WindowsSettings | `Disable-*`, `Enable-*`, `Set-*` | One registry toggle per Settings page option; `Get-Command -Module WindowsSettings` |

## Adding a command

1. Create `Modules\<Module>\Public\Verb-Noun.ps1` containing `function Verb-Noun { ... }`
   with comment-based help.
2. Add `'Verb-Noun'` to `FunctionsToExport` in the module's `.psd1`.
3. Open a new shell (or `Import-Module <Module> -Force`).

A new module is a new folder with the same three pieces; copy an existing `.psm1`
and `.psd1` and give the manifest a fresh `GUID` (`New-Guid`).
