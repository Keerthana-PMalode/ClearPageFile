# ==========================================================
# CONFIGURATION
# ==========================================================
$CertThumbprint = "EA52B801992801CAB82D7753979EA7E81804EF75"
$SourceScript   = "$env:TEMP\ClearPageFile_Tray.ps1"
$TargetScript   = "C:\ProgramData\ClearPageFile\ClearPageFile_Tray.ps1"
$TimeStampUrl   = "http://timestamp.digicert.com"

# ==========================================================
# PRE-CHECKS
# ==========================================================
if (-not (Test-Path $SourceScript)) {
    throw "Source script not found: $SourceScript"
}

# ==========================================================
# NORMALIZE ENCODING (UTF8, no BOM)
# ==========================================================
Write-Host "Normalizing encoding..." -ForegroundColor Cyan
$content = Get-Content $SourceScript -Raw
Set-Content -Path $SourceScript -Value $content -Encoding utf8

# ==========================================================
# LOAD CERTIFICATE
# ==========================================================
Write-Host "Locating code-signing certificate..." -ForegroundColor Cyan
$cert = Get-ChildItem Cert:\CurrentUser\My |
        Where-Object { $_.Thumbprint -eq $CertThumbprint -and $_.HasPrivateKey }

if (-not $cert) {
    throw "Code-signing certificate not found or private key unavailable."
}

# ==========================================================
# SIGN SCRIPT
# ==========================================================
Write-Host "Signing script..." -ForegroundColor Cyan
$result = Set-AuthenticodeSignature `
    -FilePath $SourceScript `
    -Certificate $cert `
    -HashAlgorithm SHA256 `
    -TimestampServer $TimeStampUrl

if ($result.Status -ne "Valid") {
    throw "Signing failed: $($result.Status) - $($result.StatusMessage)"
}

# ==========================================================
# VERIFY SIGNATURE
# ==========================================================
$sig = Get-AuthenticodeSignature $SourceScript
if ($sig.Status -ne "Valid") {
    throw "Signature verification failed after signing."
}

Write-Host "Signature verified." -ForegroundColor Green

# ==========================================================
# DEPLOY TO PROGRAMDATA
# ==========================================================
Write-Host "Deploying to ProgramData..." -ForegroundColor Cyan
Copy-Item -Path $SourceScript -Destination $TargetScript -Force

# ==========================================================
# LOCK PERMISSIONS
# ==========================================================
Write-Host "Locking file permissions..." -ForegroundColor Cyan

icacls $TargetScript /inheritance:r `
    /grant:r `
        SYSTEM:(R) `
        Administrators:(R) `
        Users:(RX) | Out-Null

attrib +R $TargetScript

# ==========================================================
# FINAL VERIFICATION
# ==========================================================
$finalSig = Get-AuthenticodeSignature $TargetScript
if ($finalSig.Status -ne "Valid") {
    throw "Final verification failed in ProgramData."
}

Write-Host "âœ” Update, signing, deployment, and locking completed successfully." -ForegroundColor Green
