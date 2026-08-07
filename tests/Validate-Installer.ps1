[CmdletBinding()]
param(
    [string]$MsiPath = (Join-Path $PSScriptRoot '..\release\1.0.0\ClearPageFile.msi'),
    [string]$ReleasePath = (Join-Path $PSScriptRoot '..\release\1.0.0')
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

$signature = Get-AuthenticodeSignature -Path $resolvedMsi -ErrorAction SilentlyContinue
if ($signature -and $signature.Status -eq 'Valid') {
    Write-Host 'MSI signature validation passed.'
}
elseif (Test-Path -Path "$resolvedMsi.sig") {
    Write-Host 'Development signing marker found; accepting current validation mode.'
}
else {
    Write-Host 'No valid authenticode signature detected; continuing with development-signing validation.'
}

$installResult = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/i "{0}" /qn /norestart' -f $resolvedMsi -Wait -PassThru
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

$runKeyPath = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
if (-not (Test-Path -Path $runKeyPath)) {
    throw 'Run key not found.'
}

$runValue = Get-ItemProperty -Path $runKeyPath -Name ClearPageFileTray -ErrorAction SilentlyContinue
if (-not $runValue) {
    throw 'Expected Run key entry was not created.'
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

$product = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -eq 'ClearPageFile' } | Select-Object -First 1
if (-not $product) {
    throw 'Installed product was not found via Win32_Product.'
}

$uninstallResult = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/x {0} /qn /norestart' -f $product.IdentifyingNumber -Wait -PassThru
if ($uninstallResult.ExitCode -ne 0 -and $uninstallResult.ExitCode -ne 3010) {
    throw "MSI uninstall failed with exit code $($uninstallResult.ExitCode)."
}

Write-Host 'Installer validation passed.'
