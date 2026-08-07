<#
.SYNOPSIS
    ClearPageFile Build Orchestrator

.DESCRIPTION
    Coordinates the complete ClearPageFile build pipeline:
    - Configuration loading
    - Validation
    - Payload preparation
    - MSI build
    - Signing
    - Verification
    - Release packaging

.EXAMPLE
    .\Build.ps1

.EXAMPLE
    .\Build.ps1 -Configuration Release
#>

[CmdletBinding()]
param(
    [ValidateSet(
        "Debug",
        "Release"
    )]
    [string]$Configuration = "Release",

    [switch]$Clean,

    [switch]$SkipSigning,

    [switch]$VerboseLog,

    [switch]$DryRun
)

# ------------------------------------------------------------
# Paths
# ------------------------------------------------------------

$Root = Split-Path `
    -Parent `
    $PSScriptRoot

$BuildRoot = Join-Path $Root "Build"
$ModuleRoot = Join-Path $PSScriptRoot "Modules"

$ConfigFile = Join-Path $Root "build.json"

$DistRoot = Join-Path $Root "dist"
$ReleaseRoot = Join-Path $Root "release"
$LogRoot = Join-Path $Root "logs"


# ------------------------------------------------------------
# Load Modules
# ------------------------------------------------------------

Import-Module `
    "$ModuleRoot\Build.Logging.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Configuration.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Prerequisites.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Utilities.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Verify.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Version.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Wix.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Signing.psm1" `
    -Force

Import-Module `
    "$ModuleRoot\Build.Release.psm1" `
    -Force

function Get-GitCommit {
    try {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            return "N/A"
        }

        $insideRepo = git rev-parse --is-inside-work-tree 2>$null
        if ($LASTEXITCODE -ne 0) {
            return "N/A"
        }

        return (git rev-parse --short HEAD).Trim()
    }
    catch {
        return "N/A"
    }
}

function Get-WiXVersion {
    $wixCommand = Get-Command wix -ErrorAction SilentlyContinue
    if (-not $wixCommand) {
        return $null
    }

    try {
        $output = (& wix --version 2>&1).Trim()
        return $output
    }
    catch {
        return $null
    }
}

# ------------------------------------------------------------
# Build Start
# ------------------------------------------------------------

try {

    Initialize-BuildLogging `
        -LogPath $LogRoot


    Write-BuildLog `
        "================================================"

    Write-BuildLog `
        "ClearPageFile Build Started"

    Write-BuildLog `
        "Configuration: $Configuration"


    # --------------------------------------------------------
    # Configuration
    # --------------------------------------------------------

    if (!(Test-Path $ConfigFile)) {

        throw `
            "Missing build configuration: $ConfigFile"
    }


    $BuildConfig =
    Get-BuildConfiguration `
        -Path $ConfigFile

    $BuildVersion = Get-BuildVersion -Path $ConfigFile
    $BuildVersionString = Get-BuildSemanticVersion -VersionObject $BuildVersion
    $ReleaseVersionRoot = Join-Path $ReleaseRoot $BuildVersionString

    $signingMode = 'Development'
    if ($BuildConfig.signing.mode -eq 'Production' -or $env:CLEARPAGEFILE_PFX_PATH -or $env:CLEARPAGEFILE_PFX_PASSWORD) {
        $signingMode = 'Production'
    }

    $signingPfxPath = $env:CLEARPAGEFILE_PFX_PATH
    $signingPassword = $env:CLEARPAGEFILE_PFX_PASSWORD
    $signingTimestampUrl = $env:CLEARPAGEFILE_TIMESTAMP_URL
    $signingCertificatePath = $env:CLEARPAGEFILE_CERTIFICATE_PATH

    if ($DryRun) {

        Write-BuildLog "================================="
        Write-BuildLog "DRY RUN MODE ENABLED"
        Write-BuildLog "================================="

        Write-BuildLog "Configuration: $Configuration"
        Write-BuildLog "Version: $BuildVersionString"
        Write-BuildLog "Config File: $ConfigFile"
        Write-BuildLog "Build Root: $BuildRoot"
        Write-BuildLog "Dist Folder: $DistRoot"
        Write-BuildLog "Release Folder: $ReleaseVersionRoot"

        Write-BuildLog "Payload Build: SKIPPED"
        Write-BuildLog "WiX Build: SKIPPED"
        Write-BuildLog "Signing: SKIPPED"
        Write-BuildLog "Verification: SKIPPED"

        Write-BuildLog "Dry run completed successfully"

        exit 0
    }

    Write-BuildLog `
        "Configuration loaded"

    Write-BuildLog `
        "Build version: $BuildVersionString"


    # --------------------------------------------------------
    # Clean
    # --------------------------------------------------------

    if ($Clean) {

        Write-BuildLog `
            "Cleaning previous artifacts"

        Remove-BuildArtifacts `
            -Paths @(
            $DistRoot,
            $ReleaseRoot
        )
    }


    # --------------------------------------------------------
    # Validate Environment
    # --------------------------------------------------------

    Write-BuildLog `
        "Validating prerequisites"

    Test-BuildPrerequisites


    # --------------------------------------------------------
    # Payload validation
    # --------------------------------------------------------

    Write-BuildLog `
        "Validating payload source files"

    $PayloadPath =
    Join-Path `
        $BuildRoot `
        "Payload"


    if (!(Test-Path $PayloadPath)) {

        throw `
            "Payload directory missing"
    }

    $payloadFiles = @(
        "ClearPageFile-Tray.ps1",
        "Update-ClearPageFile.ps1",
        "Update-Junction.ps1"
    )

    foreach ($file in $payloadFiles) {
        $payloadFile = Join-Path $PayloadPath $file
        if (!(Test-Path $payloadFile)) {
            throw `
                "Required payload file missing: $payloadFile"
        }
    }

    Write-BuildLog `
        "Payload validation completed. Payload files remain in source location: $PayloadPath"

    # --------------------------------------------------------
    # Build MSI
    # --------------------------------------------------------

    Write-BuildLog `
        "Building WiX Installer"

    $wixResult = Build-WixInstaller `
        -SourcePath `
        "$Root\Installer\ClearPageFile.wxs" `
        -OutputPath `
        "$DistRoot\ClearPageFile.msi"

    if (-not $wixResult) {
        throw `
            "WiX build failed. See log for details."
    }


    # --------------------------------------------------------
    # Signing
    # --------------------------------------------------------

    if (!$SkipSigning) {

        Write-BuildLog `
            "Signing artifacts"


        $signingResult = Sign-BuildArtifact `
            -Path `
            "$DistRoot\ClearPageFile.msi" `
            -Mode `
            $signingMode `
            -PfxPath `
            $signingPfxPath `
            -Password `
            $signingPassword `
            -TimestampUrl `
            $signingTimestampUrl `
            -CertificatePath `
            $signingCertificatePath

        if (-not $signingResult) {
            throw "Artifact signing failed for mode '$signingMode'."
        }
    }
    else {

        Write-BuildLog `
            "Signing skipped"
    }

    # --------------------------------------------------------
    # Metadata and checksums
    # --------------------------------------------------------

    Write-BuildLog `
        "Generating build metadata and checksums"

    $gitCommit = Get-GitCommit -RepositoryRoot $Root
    $wixVersion = Get-WiXVersion
    $buildInfoPath = Join-Path $DistRoot "build-info.json"

    $buildInfoPath = New-BuildInfoJson `
        -OutputPath $buildInfoPath `
        -BuildConfig $BuildConfig `
        -BuildConfiguration $Configuration `
        -GitCommit $gitCommit `
        -WiXVersion $wixVersion `
        -PowerShellVersion $PSVersionTable.PSVersion.ToString() `
        -BuildMachineName $env:COMPUTERNAME

    $buildInfoPath = [System.IO.Path]::ChangeExtension($buildInfoPath, 'json')

    $checksumPath = New-BuildChecksums `
        -OutputDirectory $DistRoot


    # --------------------------------------------------------
    # Verification
    # --------------------------------------------------------

    Write-BuildLog `
        "Running verification"


    Test-BuildOutput `
        -Path $DistRoot



    # --------------------------------------------------------
    # Release Package
    # --------------------------------------------------------

    Write-BuildLog `
        "Creating release package"


    New-Item `
        -ItemType Directory `
        -Path $ReleaseVersionRoot `
        -Force |
    Out-Null

    $publishedArtifacts = New-BuildReleasePackage `
        -SourcePath $DistRoot `
        -ReleasePath $ReleaseVersionRoot

    if ($publishedArtifacts.Count -eq 0) {
        Write-BuildLog `
            "No publishable artifacts were found in dist. Review build output and artifact patterns." `
            -Level 'Warning'
    }

    Write-BuildLog `
        "Source payload scripts, installer source files, and development assets are intentionally excluded from release packaging."


    # --------------------------------------------------------
    # Complete
    # --------------------------------------------------------

    Write-BuildLog `
        "Build completed successfully"

    $msiPath = Join-Path $DistRoot "ClearPageFile.msi"
    $msiSizeKB = if (Test-Path $msiPath) { [math]::Round((Get-Item $msiPath).Length / 1KB, 2) } else { "N/A" }
    $releaseStatus = if ($publishedArtifacts.Count -gt 0) { "Created Successfully" } else { "No Artifacts" }

    $checksumStatus = if (Test-Path (Join-Path $DistRoot 'SHA256SUMS.txt')) { 'Generated' } else { 'Not Generated' }
    $metadataStatus = if (Test-Path (Join-Path $DistRoot 'build-info.json')) { 'Generated' } else { 'Not Generated' }
    $signatureStatus = if (Test-Path (Join-Path $DistRoot 'ClearPageFile.msi.sig')) { 'Generated' } else { 'Not Generated' }

    Write-BuildLog "BUILD SUMMARY"
    Write-BuildLog "=============="
    Write-BuildLog "Project       : $($BuildConfig.project.name)"
    Write-BuildLog "Version       : $BuildVersionString"
    Write-BuildLog "Configuration : $Configuration"
    Write-BuildLog "Installer     : ClearPageFile.msi"
    Write-BuildLog "MSI Size      : $msiSizeKB KB"
    Write-BuildLog "SHA256        : $checksumStatus"
    Write-BuildLog "Metadata      : $metadataStatus"
    Write-BuildLog "Signature     : $signatureStatus"
    Write-BuildLog "Release Status: $releaseStatus"

    Write-BuildLog `
        "Release Location:"
    "$ReleaseVersionRoot"


}
catch {

    Write-BuildLog `
        "BUILD FAILED"

    Write-BuildLog `
        $_.Exception.Message


    exit 1
}
exit 0