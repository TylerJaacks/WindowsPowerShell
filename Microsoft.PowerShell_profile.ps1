# Commands from Modules\ (Toolbox, WindowsPrep, WindowsSettings) autoload on
# first use, since this folder's Modules\ is already on $env:PSModulePath.

if (Get-Command oh-my-posh -ErrorAction Ignore) {
    oh-my-posh init pwsh --config 'jandedobbeleer' | Invoke-Expression
}
