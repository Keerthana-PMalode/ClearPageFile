<#
.SYNOPSIS
    Validate the current environment for ClearPageFile build and release execution.
#>

[CmdletBinding()]
param()

$Root = Split-Path -Parent $PSScriptRoot
$ConfigFile = Join-Path $Root 'build.json'
$ModuleRoot = Join-Path $PSScriptRoot 'Modules'
$LogRoot = Join-Path $Root 'logs'

if (-not (Test-Path -Path $ConfigFile)) {
    Write-Error "Configuration file missing: $ConfigFile"
    exit 1
}

Import-Module "$ModuleRoot\Build.Logging.psm1" -Force
Import-Module "$ModuleRoot\Build.Configuration.psm1" -Force
Import-Module "$ModuleRoot\Build.Version.psm1" -Force

Initialize-BuildLogging -LogPath $LogRoot

$BuildConfig = Get-BuildConfiguration -Path $ConfigFile
$versionObject = Get-BuildVersion -Path $ConfigFile
$versionString = Get-BuildSemanticVersion -VersionObject $versionObject

$errors = @()
$checks = @()

Write-BuildLog "Validating CI environment"
Write-BuildLog "Version: $versionString"

if ($PSVersionTable.PSVersion.Major -lt 5) {
    $errors += 'PowerShell 5 or higher is required.'
}
else {
    $checks += "PowerShell version: $($PSVersionTable.PSVersion.ToString())"
}

$requiredPaths = @(
    (Join-Path $Root 'Installer'),
    (Join-Path $Root 'Build/Payload'),
    (Join-Path $Root 'scripts'),
    (Join-Path $Root 'docs')
)

foreach ($path in $requiredPaths) {
    if (Test-Path -Path $path) {
        $checks += "Found path: $path"
    }
    else {
        $errors += "Missing path: $path"
    }
}

$requiredFiles = @(
    (Join-Path $Root 'build.json'),
    (Join-Path $Root 'Installer/ClearPageFile.wxs'),
    (Join-Path $Root 'Build/Payload/ClearPageFile-Tray.ps1'),
    (Join-Path $Root 'Build/Payload/Update-ClearPageFile.ps1'),
    (Join-Path $Root 'Build/Payload/Update-Junction.ps1')
)

foreach ($file in $requiredFiles) {
    if (Test-Path -Path $file) {
        $checks += "Found file: $file"
    }
    else {
        $errors += "Missing file: $file"
    }
}

$dotnetVersion = $BuildConfig.tools.dotnet
$dotnetExe = Get-Command dotnet -ErrorAction SilentlyContinue
if ($dotnetExe) {
    $checks += "dotnet found: $($dotnetExe.Source)"
}
else {
    $errors += 'dotnet is not available on PATH.'
}

$wixExe = Get-Command wix -ErrorAction SilentlyContinue
if ($wixExe) {
    $checks += "wix found: $($wixExe.Source)"
}
else {
    $errors += 'wix is not available on PATH.'
}

$resolvedSigningMode = if ($BuildConfig.signing.mode -eq 'Production' -or $env:CLEARPAGEFILE_PFX_PATH -or $env:CLEARPAGEFILE_PFX_PASSWORD) { 'Production' } else { 'Development' }
if ($BuildConfig.tools.signtool -eq $true) {
    $signtoolExe = Get-Command signtool -ErrorAction SilentlyContinue
    if ($signtoolExe) {
        $checks += "signtool found on PATH for $resolvedSigningMode signing."
    }
    else {
        $errors += "signtool is required for $resolvedSigningMode signing but was not found on PATH."
    }
}

if ($errors.Count -gt 0) {
    Write-BuildLog 'Environment validation failed' -Level 'Error'
    foreach ($errorMessage in $errors) {
        Write-BuildLog $errorMessage -Level 'Error'
    }
    exit 1
}

Write-BuildLog 'Environment validation completed successfully'
foreach ($checkMessage in $checks) {
    Write-BuildLog $checkMessage
}

exit 0
