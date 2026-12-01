# Each function lives in its own file: Public\ is exported, Private\ is internal.
$public = @(Get-ChildItem -Path "$PSScriptRoot\Public\*.ps1" -ErrorAction Ignore)
$private = @(Get-ChildItem -Path "$PSScriptRoot\Private\*.ps1" -ErrorAction Ignore)

foreach ($file in $private + $public) {
    . $file.FullName
}

Export-ModuleMember -Function $public.BaseName
