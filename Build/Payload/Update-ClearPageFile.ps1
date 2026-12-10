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

# SIG # Begin signature block
# MIIFsAYJKoZIhvcNAQcCoIIFoTCCBZ0CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCBb7QzkK1uZUHVY
# YPClOpWsvj0UoH1QDy4WWFHiZedK2KCCAxwwggMYMIICAKADAgECAhAj2IQzmbR3
# mknSBlYHymmzMA0GCSqGSIb3DQEBCwUAMCQxIjAgBgNVBAMMGUNsZWFyUGFnZUZp
# bGUgRGV2ZWxvcG1lbnQwHhcNMjYwNzEyMjEwNTUwWhcNMzEwNzEyMjExNTUwWjAk
# MSIwIAYDVQQDDBlDbGVhclBhZ2VGaWxlIERldmVsb3BtZW50MIIBIjANBgkqhkiG
# 9w0BAQEFAAOCAQ8AMIIBCgKCAQEAy1ovTykgRjdVJtnlEHQTLNoxVBXI1xcqJLG5
# a4Wnc6qfuDC/+AeIlhi+Ns9enr/2dHYAn3sg6hpBLXgv8R6nCep+5rc6E5Gx94SW
# /nPyKnuD2Ez9RyZ71/x8TbXjKQL0S7cUBSJ8pgDyRWWEcvg2vDSGA/vd6tq+DBIz
# vUI4rzIvojy/r/qKEO6rDLq7Iooa4MmIcFI5K57jNaku8RTL65T2usvoFglWjNvi
# JxPKrcmGDp5CBiBUz3TI5mx+NptDy9AzumA0c56GPGqnyGDqBanwihwzDuX9Q0fF
# CoOhB4ThLRjroNoKNSwy6rirQ+UD5+0rg+jDM+X3VgGhdIcAvQIDAQABo0YwRDAO
# BgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMwHQYDVR0OBBYEFGrX
# dzP0L2kTb+w3aehIXABZPPYMMA0GCSqGSIb3DQEBCwUAA4IBAQCwLxlrJFzsHFge
# YRNtS8LLFoi7dg00a+g4/tt91JG9Gsx7LwEafL7nS7hyyioUXV2CawxgWI+kuJaH
# VrUNArwPSf3AE4kRjgXX88B4V3S8Nq+kpRCZoaRdlsJqe2ancrPorXfCMVcvxSMt
# /5NiNQL+NQO8c1xWwzIOL54yr6MU6YnouuxvSFAVYV2pNmU0JllNWkW7hQcvJZhH
# 0d6VvOqrseEaHc0yrXbBiiVSx3aR/RETVw4k1Df8zdhr4DMM/WvdysaXfH0rmtty
# aWutIIKQ48R/ahaF8u+Go4zoNcQoqS9XSbmhWxnnLsAMYOEACV76SMHV0TwvvYJz
# qGvLmjxXMYIB6jCCAeYCAQEwODAkMSIwIAYDVQQDDBlDbGVhclBhZ2VGaWxlIERl
# dmVsb3BtZW50AhAj2IQzmbR3mknSBlYHymmzMA0GCWCGSAFlAwQCAQUAoIGEMBgG
# CisGAQQBgjcCAQwxCjAIoAKAAKECgAAwGQYJKoZIhvcNAQkDMQwGCisGAQQBgjcC
# AQQwHAYKKwYBBAGCNwIBCzEOMAwGCisGAQQBgjcCARUwLwYJKoZIhvcNAQkEMSIE
# IC3FUR8EKQ/Hzsmx4lyld8PqMotGy2tfjpvT5vyg9eRQMA0GCSqGSIb3DQEBAQUA
# BIIBADK8N8plgPucKRilK7F59pr6f+cTTwocrhF7//KwoaypRsMYwCLRzlhE+Q1r
# YqJ9t/ku0Jr1yBm2OiU4PH5/eJuSVgiaG8oaEpOWB3kOjQrFCALXhHamL6407TF8
# yFy4cmxKoZ0t+axtj0EuMQcpAuHOEn0YMrt9IbalHowIN1lScl6eXS8EXaRxYqV7
# R0zeZxQyVU6fxPEU2LSBXdrwu6FQ91qhLCgGosezqXLqGovMsnWQlD/mLV6ynZRA
# edHJsbjL2wmw5hTfl/MrTDpuKK4btYU3ZIJ/Ff2gAFRJISWhUQpYCgDIXxv/b0/t
# mrQYYTvMpKkvwx9SYRpIpEaiTLg=
# SIG # End signature block
