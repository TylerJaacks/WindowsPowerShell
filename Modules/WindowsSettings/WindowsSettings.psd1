@{
    RootModule        = 'WindowsSettings.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '7b4ec803-a4dc-4339-a197-025dc1cd755d'
    Author            = 'Tyler Jaacks'
    Description       = 'Registry tweaks for Windows Settings pages, one function per toggle.'
    PowerShellVersion = '5.1'

    # Keep in sync with the files in Public\ so the commands autoload.
    FunctionsToExport = @(
        'Disable-CustomInkingTypingPersonalization'
        'Disable-LetAppsShowMePersonalizedAdsByUsingMyAdvertisingID'
        'Disable-LetWebsitesShowMeLocallyRelevantContentByUsingByAccessingMyLanguageList'
        'Disable-LetWindowsImproveStartAndSearchResultsByTrackingAppLaunches'
        'Disable-ShowMeNotificationsInTheSettingsApp'
        'Disable-ShowMeSuggestedContentInTheSettingsApp'
        'Disable-StoreMySearchHistoryOnThisDeviceToImproveSearchResults'
        'Enable-FindMyFilesEnhancedSearch'
        'Set-ContinuousInnovationOptIn'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
}
