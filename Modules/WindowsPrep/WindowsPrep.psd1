@{
    RootModule        = 'WindowsPrep.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'ed82cea9-e3eb-46f7-9fdf-f265602634f1'
    Author            = 'Tyler Jaacks'
    Description       = 'Setting up a fresh Windows machine: app installers and scheduled tasks.'
    PowerShellVersion = '5.1'

    # Keep in sync with the files in Public\ so the commands autoload.
    FunctionsToExport = @(
        'Get-GameLauncherInstaller'
        'Register-SyncthingTask'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
}
