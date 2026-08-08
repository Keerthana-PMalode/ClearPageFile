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
Import-Module "$PSScriptRoot\Modules\Build.Release.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.ReleaseValidation.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.Signing.psm1" -Force

Initialize-BuildLogging -LogPath (Join-Path $Root 'logs')

$versionObject = Get-BuildVersion -Path $BuildConfigPath
$versionString = Get-BuildSemanticVersion -VersionObject $versionObject

Write-BuildLog "Release entrypoint started"
Write-BuildLog "Configuration source: $BuildConfigPath"
Write-BuildLog "Version: $versionString"

$signingMode = if ($BuildConfig.signing.mode -eq 'Production' -or $env:CLEARPAGEFILE_PFX_PATH -or $env:CLEARPAGEFILE_PFX_PASSWORD) { 'Production' } else { 'Development' }
$signingSecretPath = $env:CLEARPAGEFILE_PFX_PATH
$signingSecretPassword = $env:CLEARPAGEFILE_PFX_PASSWORD
$signingSecretTimestamp = $env:CLEARPAGEFILE_TIMESTAMP_URL
$signingSecretCertificate = $env:CLEARPAGEFILE_CERTIFICATE_PATH

if ($signingMode -eq 'Production' -and -not $signingSecretPath) {
    Write-BuildLog 'Production signing requested but no PFX path secret was provided.' -Level 'Error'
    exit 1
}

if ($signingMode -eq 'Production' -and -not $signingSecretPassword) {
    Write-BuildLog 'Production signing requested but no PFX password secret was provided.' -Level 'Error'
    exit 1
}

if ($signingMode -eq 'Production') {
    Write-BuildLog 'Production signing mode enabled using GitHub secrets.'
}
else {
    Write-BuildLog 'Development signing mode enabled.'
}

& "$PSScriptRoot\Build.ps1" -Configuration Release -SkipSigning:$false
if ($LASTEXITCODE -ne 0) {
    Write-BuildLog "Build failed with exit code $LASTEXITCODE; release packaging will not continue." -Level 'Error'
    exit $LASTEXITCODE
}

$DistRoot = Join-Path $Root 'dist'
$ReleaseRoot = Join-Path $Root 'release'
$ReleaseVersionRoot = Join-Path $ReleaseRoot $versionString

Write-BuildLog "Creating release package: $ReleaseVersionRoot"
$publishedArtifacts = New-BuildReleasePackage -SourcePath $DistRoot -ReleasePath $ReleaseVersionRoot
if ($publishedArtifacts.Count -eq 0) {
    Write-BuildLog 'Release packaging produced no artifacts.' -Level 'Error'
    exit 1
}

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
