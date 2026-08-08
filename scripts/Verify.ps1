<#
.SYNOPSIS
Verifies ClearPageFile build or release artifacts.

.DESCRIPTION
Verification is performed against either the build output in dist/
or the packaged release in release/.

Build mode:
Verifies the dist/ build output.

Release mode:
Verifies the release package and compares it against dist/
where required by the release validation module.

.EXAMPLE
.\scripts\Verify.ps1 -ArtifactPath .\dist -VerificationMode Build

.EXAMPLE
.\scripts\Verify.ps1 -ArtifactPath .\release\1.0.0 -VerificationMode Release
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ArtifactPath,

    [ValidateSet('Build', 'Release')]
    [string]$VerificationMode = 'Build'
)

# ------------------------------------------------------------
# Repository paths
# ------------------------------------------------------------

$Root = Split-Path -Parent $PSScriptRoot

$BuildConfigPath = Join-Path $Root 'build.json'
$ModuleRoot = Join-Path $PSScriptRoot 'Modules'
$LogRoot = Join-Path $Root 'logs'
$DistRoot = Join-Path $Root 'dist'
$ReleaseRoot = Join-Path $Root 'release'

# ------------------------------------------------------------
# Resolve artifact path
# ------------------------------------------------------------

if ([System.IO.Path]::IsPathRooted($ArtifactPath)) {
    $ResolvedArtifactPath = $ArtifactPath
}
else {
    $ResolvedArtifactPath = Join-Path $Root $ArtifactPath
}

$ResolvedArtifactPath = [System.IO.Path]::GetFullPath($ResolvedArtifactPath)

# ------------------------------------------------------------
# Validate required repository files
# ------------------------------------------------------------

if (-not (Test-Path -LiteralPath $BuildConfigPath -PathType Leaf)) {
    throw "Configuration file missing: $BuildConfigPath"
}

if (-not (Test-Path -LiteralPath $ResolvedArtifactPath -PathType Container)) {
    throw "Artifact path not found: $ResolvedArtifactPath"
}

# ------------------------------------------------------------
# Load build modules
# ------------------------------------------------------------

Import-Module "$ModuleRoot\Build.Logging.psm1" -Force
Import-Module "$ModuleRoot\Build.Configuration.psm1" -Force
Import-Module "$ModuleRoot\Build.Version.psm1" -Force
Import-Module "$ModuleRoot\Build.ReleaseValidation.psm1" -Force
Import-Module "$ModuleRoot\Build.Verify.psm1" -Force

# ------------------------------------------------------------
# Initialize logging
# ------------------------------------------------------------

Initialize-BuildLogging -LogPath $LogRoot

# ------------------------------------------------------------
# Load configuration and version
# ------------------------------------------------------------

$BuildConfig = Get-BuildConfiguration -Path $BuildConfigPath

$versionObject = Get-BuildVersion -Path $BuildConfigPath

$versionString = Get-BuildSemanticVersion -VersionObject $versionObject

# ------------------------------------------------------------
# Resolve verification paths
# ------------------------------------------------------------

if ($VerificationMode -eq 'Build') {
    $DistPath = $ResolvedArtifactPath
    $ReleasePath = $ResolvedArtifactPath
}
else {
    $DistPath = [System.IO.Path]::GetFullPath($DistRoot)
    $ReleasePath = $ResolvedArtifactPath

    if (-not (Test-Path -LiteralPath $DistPath -PathType Container)) {
        throw "Build output path not found: $DistPath"
    }
}

# ------------------------------------------------------------
# Start verification
# ------------------------------------------------------------

Write-BuildLog "Starting $VerificationMode artifact verification"
Write-BuildLog "Repository root: $Root"
Write-BuildLog "Artifact path: $ResolvedArtifactPath"
Write-BuildLog "Dist path: $DistPath"
Write-BuildLog "Release path: $ReleasePath"
Write-BuildLog "Expected version: $versionString"

# ------------------------------------------------------------
# Build verification
# ------------------------------------------------------------

if ($VerificationMode -eq 'Build') {

    $buildOutputValid = Test-BuildOutput -Path $DistPath

    $integrityResult = Test-BuildArtifactIntegrity `
        -DistPath $DistPath `
        -ReleasePath $ReleasePath `
        -BuildConfig $BuildConfig `
        -ExpectedVersion $versionString

    # Normalize the result so that this script always has
    # Success and Errors properties to work with.
    $integritySuccess = $true
    $integrityErrors = @()

    if ($null -ne $integrityResult) {
        if ($null -ne $integrityResult.PSObject.Properties['Success']) {
            $integritySuccess = [bool]$integrityResult.Success
        }

        if ($null -ne $integrityResult.PSObject.Properties['Errors']) {
            $integrityErrors = @($integrityResult.Errors)
        }
    }

    if (-not $buildOutputValid) {
        $integritySuccess = $false
        $integrityErrors += 'Build output validation failed.'
    }

    $verificationResult = [PSCustomObject]@{
        Success = $integritySuccess
        Errors  = @($integrityErrors)
    }
}

# ------------------------------------------------------------
# Release verification
# ------------------------------------------------------------

else {

    $verificationResult = Test-BuildRelease `
        -DistPath $DistPath `
        -ReleasePath $ReleasePath `
        -BuildConfig $BuildConfig `
        -ExpectedVersion $versionString
}

# ------------------------------------------------------------
# Verification summary
# ------------------------------------------------------------

$summaryTitle = if ($VerificationMode -eq 'Build') {
    'BUILD VERIFICATION SUMMARY'
}
else {
    'RELEASE VERIFICATION SUMMARY'
}

if ($verificationResult.Success) {

    Write-BuildLog $summaryTitle

    Write-BuildLog ('=' * $summaryTitle.Length)

    Write-BuildLog "Project: $($BuildConfig.project.name)"
    Write-BuildLog "Version: $versionString"
    Write-BuildLog 'Artifact: ClearPageFile.msi'
    Write-BuildLog "Repository root: $Root"
    Write-BuildLog "Artifact path: $ResolvedArtifactPath"
    Write-BuildLog "Dist path: $DistPath"
    Write-BuildLog "Release path: $ReleasePath"
    Write-BuildLog "Checksum: $($BuildConfig.artifacts.generateChecksums)"
    Write-BuildLog "Signature: $($BuildConfig.artifacts.verifySignatures)"
    Write-BuildLog 'Result: SUCCESS'

    exit 0
}

# ------------------------------------------------------------
# Verification failure summary
# ------------------------------------------------------------

Write-BuildLog $summaryTitle -Level 'Error'

Write-BuildLog (
    '=' * $summaryTitle.Length
) -Level 'Error'

Write-BuildLog "Project: $($BuildConfig.project.name)" -Level 'Error'
Write-BuildLog "Version: $versionString" -Level 'Error'
Write-BuildLog 'Artifact: ClearPageFile.msi' -Level 'Error'
Write-BuildLog "Repository root: $Root" -Level 'Error'
Write-BuildLog "Artifact path: $ResolvedArtifactPath" -Level 'Error'
Write-BuildLog "Dist path: $DistPath" -Level 'Error'
Write-BuildLog "Release path: $ReleasePath" -Level 'Error'
Write-BuildLog "Checksum: $($BuildConfig.artifacts.generateChecksums)" -Level 'Error'
Write-BuildLog "Signature: $($BuildConfig.artifacts.verifySignatures)" -Level 'Error'
Write-BuildLog 'Result: FAILED' -Level 'Error'

foreach ($errorMessage in @($verificationResult.Errors)) {
    Write-BuildLog $errorMessage -Level 'Error'
}

exit 1