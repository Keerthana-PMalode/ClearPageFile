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
# MIIHMgYJKoZIhvcNAQcCoIIHIzCCBx8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUaXbzQn3U8aizUsFVgNGngXlf
# Be2gggQ2MIIEMjCCApqgAwIBAgIQFczrxLVXKZBIaj0QZ7vM1TANBgkqhkiG9w0B
# AQsFADAxMS8wLQYDVQQDDCZDbGVhclBhZ2VGaWxlIERldmVsb3BtZW50IENvZGUg
# U2lnbmluZzAeFw0yNjA3MjUxMjI5MjhaFw0yOTA3MjUxMjM5MjhaMDExLzAtBgNV
# BAMMJkNsZWFyUGFnZUZpbGUgRGV2ZWxvcG1lbnQgQ29kZSBTaWduaW5nMIIBojAN
# BgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEA12ecqFEo+91IEKBK7f8ZYa4Spma0
# QAyHQOg1peG/Wi8E37YTYOopbAnlCm7q5xKHJzDN+Tojgw+Vy2D6iCp6CLxW9z2q
# piHVKdkz19boPvgLUCLLxGezn0dhPW3v/ljpvdyhqWXCaM5eF3RWfmJgspqt7N6A
# wCW2z6XGV1h/wYzZTAGMQP7fsCHjEk3cx+fblEdjAFW8PrEQsopCcy8RkzrMuFGC
# COWUMwA3E9T7WCDxOgBQ39SYhy0/wFpaEAFMKc47arPdW/yAkjEwA4hP0eL3kYfX
# 26g8Zy84TXL3iusElM1eWSEmPHdONscoZJpzfwBuR8M6XQ1MSy0fM+XX38Hp4Qjg
# 5RbleaMm3yM4FvcCobIKRnUJbCHeMxTALLlNSaZUPslXNHPM5bIMjh5PmqftKthm
# 4dL5tdE/lsKdX4dd3X/RBqU2/egkCgCwP85AS0dK1C04z5IjFrsdFQgTCYGApjv6
# B3kQHdhBdYon2PKK0GccRB4w2bOIm1AD/OJVAgMBAAGjRjBEMA4GA1UdDwEB/wQE
# AwIHgDATBgNVHSUEDDAKBggrBgEFBQcDAzAdBgNVHQ4EFgQUKfM0L7eVujjlQODD
# 51F9XfowS7gwDQYJKoZIhvcNAQELBQADggGBAC1a4jX0i60Aps+lXqX99S6RDDK5
# /QyOH4LmZXo5pm9zMPhrJ2pozlj3EqV9od3oI/sGxZqQkYrQuWuD2QqINeSqSlgO
# q+cGvQMRfZvsBssYvZi3NLOx7NZPe37Faaj/u52mjig/EowZmp+tgET1YAXpeScF
# EmM7usjHybyTjSkohCl974CdaW7ydocL+D8CPfFt3NxPbKHCyCfTj4kYlIgfp8ys
# hARDQ+lyXvsZxqQ8TZDyjxRwraUXcLqQ6Bmh/K0AbbqvzSlX0iJ4NFoSfWrkkuk9
# wFV0ajvXtybqQKM0KasrNZEvIpOJ/BQwJZB5V6WNss9FpsZ/ySMiBwFzR0AGLsNi
# iL7qiDZpF3fdDIdUvfLoomoO+HRePy+Nie5sHemHlWr7YZrf9ImbonJGD3Ptt9n2
# kUCWlez2MAoO3Ln76/XFZ4X0IR7tMRSCa4U9gLNa5Z0A9rSrQUaswyHv1Cj2oNcD
# O8c+tXVT62oLimaO0DP3i0iwDTloLlmiIsulCjGCAmYwggJiAgEBMEUwMTEvMC0G
# A1UEAwwmQ2xlYXJQYWdlRmlsZSBEZXZlbG9wbWVudCBDb2RlIFNpZ25pbmcCEBXM
# 68S1VymQSGo9EGe7zNUwCQYFKw4DAhoFAKB4MBgGCisGAQQBgjcCAQwxCjAIoAKA
# AKECgAAwGQYJKoZIhvcNAQkDMQwGCisGAQQBgjcCAQQwHAYKKwYBBAGCNwIBCzEO
# MAwGCisGAQQBgjcCARUwIwYJKoZIhvcNAQkEMRYEFHSzyU+HCTvLkCoSJsn1ByJE
# SmkZMA0GCSqGSIb3DQEBAQUABIIBgMDSSqG01xOOzxcCSHmvkaz/QNZCWH8UltU5
# U2y63Yx7IU3vMm0e87FwstccO+tXnU1F+lWmuJEX6cvHe977vgeRl8q/sF9n/vYH
# OGsEPxRE8oUinGQvQwHsrIG71oFshzMweqgPCOfrYRHZwWsxD1JVf51iyxla2tvX
# JZuCjveQR3pRUT3gLJMWI/YSJ9flSeDZHPZ9G6ifOOCtWI+2N8evTHTmw0Flh6lA
# CyluV/Av4p+0p/7DOQGs+cEhSFbmS/KwYUD3gTphLnY4F3x6yPOCd+1X5FnG5fRO
# 4bWtcYydnpMxTPFkEkFFs3+9uGI/pEhoXgUqffkvfLL4BLB1EmfX/d8/Qh4SKLCK
# JuSgQjbAzX4fN23L3q8wQvrwOlipv3htGCs6AQb4RArOVLgKjLQPgH8M3NqJZFAZ
# 5NIjlypa9UVn0OWbhui3xS4aC7V2O01It/Ivi19GafMNFj9ZvPFRg41a+ruvha7G
# yHeni3k0gKFlsop4TQchfgILIZiU6A==
# SIG # End signature block
