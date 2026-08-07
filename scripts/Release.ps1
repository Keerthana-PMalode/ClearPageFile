<#
.SYNOPSIS
    ClearPageFile Release Entrypoint

.DESCRIPTION
    Executes the build pipeline and packages a complete release.
#>

[CmdletBinding()]
param(
    [string]$Version
)

$Root = Split-Path -Parent $PSScriptRoot
$BuildConfigPath = Join-Path $Root 'build.json'

if (-not (Test-Path -Path $BuildConfigPath)) {
    throw "Configuration file missing: $BuildConfigPath"
}

$BuildConfig = Get-Content -Path $BuildConfigPath -Raw | ConvertFrom-Json

if ($Version) {
    $expectedVersion = [string]$Version
    $parts = $expectedVersion -split '\.'
    if ($parts.Count -ne 3) {
        throw "Version must be supplied as MAJOR.MINOR.PATCH"
    }

    $versionConfig = [PSCustomObject]@{
        major = [int]$parts[0]
        minor = [int]$parts[1]
        patch = [int]$parts[2]
    }

    if ($BuildConfig.version.major -ne $versionConfig.major -or
        $BuildConfig.version.minor -ne $versionConfig.minor -or
        $BuildConfig.version.patch -ne $versionConfig.patch) {
        throw "Supplied version does not match build.json. Update build.json or omit -Version."
    }
}

Import-Module "$PSScriptRoot\Modules\Build.Logging.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.Configuration.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.Version.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.ReleaseValidation.psm1" -Force

Initialize-BuildLogging -LogPath (Join-Path $Root 'logs')

$versionObject = Get-BuildVersion -Path $BuildConfigPath
$versionString = Get-BuildSemanticVersion -VersionObject $versionObject

Write-BuildLog "Release entrypoint started"
Write-BuildLog "Configuration source: $BuildConfigPath"
Write-BuildLog "Version: $versionString"

& "$PSScriptRoot\Build.ps1" -Configuration Release

$DistRoot = Join-Path $Root 'dist'
$ReleaseRoot = Join-Path $Root 'release'
$ReleaseVersionRoot = Join-Path $ReleaseRoot $versionString
$releaseResult = Test-BuildRelease -DistPath $DistRoot -ReleasePath $ReleaseVersionRoot -BuildConfig $BuildConfig -ExpectedVersion $versionString

if ($releaseResult.Success) {
    Write-BuildLog "Release validation completed successfully"
}
else {
    Write-BuildLog "Release validation failed" -Level 'Error'
    foreach ($errorMessage in $releaseResult.Errors) {
        Write-BuildLog $errorMessage -Level 'Error'
    }
    exit 1
}

Write-BuildLog "Release summary: $versionString"
