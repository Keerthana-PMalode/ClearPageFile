<#
.SYNOPSIS
    ClearPageFile verification entrypoint.
#>

[CmdletBinding()]
param(
    [string]$ReleasePath
)

$Root = Split-Path -Parent $PSScriptRoot
$BuildConfigPath = Join-Path $Root 'build.json'
$ModuleRoot = Join-Path $PSScriptRoot 'Modules'
$LogRoot = Join-Path $Root 'logs'

if (-not (Test-Path -Path $BuildConfigPath)) {
    throw "Configuration file missing: $BuildConfigPath"
}

Import-Module "$ModuleRoot\Build.Logging.psm1" -Force
Import-Module "$ModuleRoot\Build.Configuration.psm1" -Force
Import-Module "$ModuleRoot\Build.Version.psm1" -Force
Import-Module "$ModuleRoot\Build.ReleaseValidation.psm1" -Force
Import-Module "$ModuleRoot\Build.Verify.psm1" -Force

Initialize-BuildLogging -LogPath $LogRoot

$BuildConfig = Get-BuildConfiguration -Path $BuildConfigPath
$versionObject = Get-BuildVersion -Path $BuildConfigPath
$versionString = Get-BuildSemanticVersion -VersionObject $versionObject

if (-not $ReleasePath) {
    $ReleasePath = Join-Path $Root 'release'
}

$ReleasePath = [System.IO.Path]::GetFullPath($ReleasePath)

Write-BuildLog "Starting release verification"
Write-BuildLog "Release path: $ReleasePath"

$releaseResult = Test-BuildRelease -DistPath $ReleasePath -ReleasePath $ReleasePath -BuildConfig $BuildConfig -ExpectedVersion $versionString

if ($releaseResult.Success) {
    Write-BuildLog "RELEASE VERIFICATION SUMMARY"
    Write-BuildLog "=========================="
    Write-BuildLog "Project: $($BuildConfig.project.name)"
    Write-BuildLog "Version: $versionString"
    Write-BuildLog "Artifact: ClearPageFile.msi"
    Write-BuildLog "Checksum: $($BuildConfig.artifacts.generateChecksums)"
    Write-BuildLog "Signature: $($BuildConfig.artifacts.verifySignatures)"
    Write-BuildLog "Result: SUCCESS"
    exit 0
}

Write-BuildLog "RELEASE VERIFICATION SUMMARY" -Level 'Error'
Write-BuildLog "==========================" -Level 'Error'
Write-BuildLog "Project: $($BuildConfig.project.name)" -Level 'Error'
Write-BuildLog "Version: $versionString" -Level 'Error'
Write-BuildLog "Artifact: ClearPageFile.msi" -Level 'Error'
Write-BuildLog "Checksum: $($BuildConfig.artifacts.generateChecksums)" -Level 'Error'
Write-BuildLog "Signature: $($BuildConfig.artifacts.verifySignatures)" -Level 'Error'
Write-BuildLog "Result: FAILED" -Level 'Error'

foreach ($errorMessage in $releaseResult.Errors) {
    Write-BuildLog $errorMessage -Level 'Error'
}

exit 1
