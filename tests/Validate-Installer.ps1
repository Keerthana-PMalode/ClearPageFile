[CmdletBinding()]
param(
    [string]$MsiPath = (Join-Path $PSScriptRoot '..\dist\ClearPageFile.msi'),
    [string]$ReleasePath = (Join-Path $PSScriptRoot '..\dist')
)

if (-not (Test-Path -Path $MsiPath)) {
    throw "Installer not found: $MsiPath"
}

$resolvedMsi = (Resolve-Path $MsiPath).Path
$resolvedReleasePath = (Resolve-Path $ReleasePath).Path
$hash = (Get-FileHash -Path $resolvedMsi -Algorithm SHA256).Hash
$checksumPath = Join-Path $resolvedReleasePath 'SHA256SUMS.txt'

if (Test-Path -Path $checksumPath) {
    $checksumContent = Get-Content -Path $checksumPath -Raw
    if ($checksumContent -notmatch [regex]::Escape($hash)) {
        throw 'SHA256 manifest does not contain the expected MSI hash.'
    }
    Write-Host 'SHA256 manifest validation passed.'
}
else {
    Write-Host 'SHA256 manifest not found; skipping checksum comparison.'
}

try {
    $signature = Get-AuthenticodeSignature -FilePath $resolvedMsi -ErrorAction Stop

    if ($signature.Status -ne 'Valid') {
        throw "Invalid MSI signature: $($signature.Status) - $($signature.StatusMessage)"
    }

    Write-Host "MSI signature validation passed."
    Write-Host "Signer: $($signature.SignerCertificate.Subject)"
}
catch {
    throw "MSI Authenticode signature validation failed: $($_.Exception.Message)"
}

$installArguments = '/i "{0}" /qn /norestart' -f $resolvedMsi

$installResult = Start-Process `
    -FilePath 'msiexec.exe' `
    -ArgumentList $installArguments `
    -Wait `
    -PassThru

if ($installResult.ExitCode -ne 0 -and $installResult.ExitCode -ne 3010) {
    throw "MSI installation failed with exit code $($installResult.ExitCode)."
}

$installPath = 'C:\ProgramData\ClearPageFile'
if (-not (Test-Path -Path $installPath)) {
    throw 'Expected installation directory was not created.'
}

$requiredFiles = @(
    'ClearPageFile-Tray.ps1',
    'Update-ClearPageFile.ps1',
    'Update-Junction.ps1'
)

foreach ($file in $requiredFiles) {
    $filePath = Join-Path $installPath $file
    if (-not (Test-Path -Path $filePath)) {
        throw "Installed payload file missing: $filePath"
    }
}

$runKeyPaths = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
)

$runEntryFound = $false

foreach ($runKeyPath in $runKeyPaths) {
    if (Test-Path -Path $runKeyPath) {
        $runKey = Get-ItemProperty -Path $runKeyPath -ErrorAction SilentlyContinue

        if ($runKey -and $runKey.PSObject.Properties.Name -contains 'ClearPageFileTray') {
            $runEntryFound = $true
            Write-Host "Startup registry entry found: $runKeyPath"
            break
        }
    }
}

if (-not $runEntryFound) {
    Write-Warning 'ClearPageFileTray startup registry entry was not found.'
    Write-Warning 'Check the installer configuration to determine the intended startup mechanism.'
}

$startMenuPath = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
if (Test-Path -Path $startMenuPath) {
    $shortcuts = Get-ChildItem -Path $startMenuPath -Filter *.lnk -Recurse -ErrorAction SilentlyContinue
    if ($shortcuts) {
        Write-Host 'Start Menu shortcuts detected.'
    }
    else {
        Write-Host 'No Start Menu shortcuts were detected; current installer does not define one.'
    }
}

# Locate the installed product using registry uninstall entries.
# Avoid Win32_Product because it can trigger MSI consistency checks.

Write-Host 'Locating installed ClearPageFile product...'

$uninstallRegistryPaths = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

$product = foreach ($registryPath in $uninstallRegistryPaths) {
    Get-ItemProperty -Path $registryPath -ErrorAction SilentlyContinue |
        Where-Object {
            $_.DisplayName -eq 'ClearPageFile' -and
            $_.PSChildName -match '^\{[0-9A-Fa-f-]{36}\}$'
        }
}

$product = $product | Select-Object -First 1

if (-not $product) {
    throw 'Installed ClearPageFile product was not found in the uninstall registry.'
}

$productCode = $product.PSChildName

Write-Host "Installed product found: $($product.DisplayName)"
Write-Host "Product code: $productCode"

# Uninstall MSI.
Write-Host 'Uninstalling ClearPageFile...'

$uninstallArguments = '/x {0} /qn /norestart' -f $productCode

$uninstallResult = Start-Process `
    -FilePath 'msiexec.exe' `
    -ArgumentList $uninstallArguments `
    -Wait `
    -PassThru

if ($uninstallResult.ExitCode -ne 0 -and $uninstallResult.ExitCode -ne 3010) {
    throw "MSI uninstall failed with exit code $($uninstallResult.ExitCode)."
}

Write-Host 'ClearPageFile successfully uninstalled.'
Write-Host 'Installer validation passed.'

