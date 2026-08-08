<#
.SYNOPSIS
    Signs a build artifact using the configured signing mode.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Path,

    [ValidateSet('Development','Production')]
    [string]$Mode = 'Development',

    [string]$PfxPath,

    [string]$Password,

    [string]$TimestampUrl
)

$Root = Split-Path -Parent $PSScriptRoot
Import-Module "$PSScriptRoot\Modules\Build.Logging.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.Signing.psm1" -Force

Initialize-BuildLogging -LogPath (Join-Path $Root 'logs')

$buildConfig = Get-Content -Path (Join-Path $Root 'build.json') -Raw | ConvertFrom-Json
if (-not $TimestampUrl) {
    $TimestampUrl = $buildConfig.signing.timestampUrl
}

$expectedThumbprint = if ($Mode -eq 'Development') {
    $buildConfig.signing.developmentThumbprint
}
else {
    $buildConfig.signing.productionThumbprint
}

$result = Sign-BuildArtifact `
    -Path $Path `
    -Mode $Mode `
    -PfxPath $PfxPath `
    -Password $Password `
    -TimestampUrl $TimestampUrl `
    -DevelopmentThumbprint $buildConfig.signing.developmentThumbprint `
    -ExpectedThumbprint $expectedThumbprint
if (-not $result) {
    throw "Signing failed for $Path"
}

Write-BuildLog "Signing completed successfully for $Path"
