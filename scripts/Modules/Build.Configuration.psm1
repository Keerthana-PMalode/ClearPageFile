function Get-BuildConfiguration {

    param(
        [string]$Path
    )

    if (!(Test-Path $Path)) {
        throw "Configuration file missing"
    }

    return Get-Content `
        $Path `
        -Raw |
        ConvertFrom-Json
}


Export-ModuleMember -Function *