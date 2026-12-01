@{
    RootModule        = 'Toolbox.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'c47d4140-00db-463f-b507-acdf783a8c58'
    Author            = 'Tyler Jaacks'
    Description       = 'Everyday utilities: file cleanup, Explorer, Open With registry repair, credentials.'
    PowerShellVersion = '7.0'

    # Keep in sync with the files in Public\ so the commands autoload.
    FunctionsToExport = @(
        'Find-BrokenOpenWith'
        'Remove-BrokenOpenWith'
        'Remove-EmptyFolders'
        'Remove-XboxCredentials'
        'Restart-Explorer'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
}
