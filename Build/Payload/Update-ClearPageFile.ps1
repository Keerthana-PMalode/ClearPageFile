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
# MIIcHQYJKoZIhvcNAQcCoIIcDjCCHAoCAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCDNrknkHx/xq530
# 9xTLcWIG6WOmiyPig/YBmf//Lwb3aqCCFlwwggMeMIICBqADAgECAhA6h/SIihMK
# mU1TSNjKZeJ9MA0GCSqGSIb3DQEBCwUAMCcxJTAjBgNVBAMMHENsZWFyUGFnZUZp
# bGUgU2NyaXB0IFNpZ25pbmcwHhcNMjYwMTMxMDE1MTA1WhcNMjcwMTMxMDIxMTA1
# WjAnMSUwIwYDVQQDDBxDbGVhclBhZ2VGaWxlIFNjcmlwdCBTaWduaW5nMIIBIjAN
# BgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAwgNReUdNvcmjP8NSokaEgP7iza1v
# /cVz6lYmf6pFBY8gsTCq0icTMmZ2DGyFj4+yvx0A18Ijdav6xZNFCYUOBfWmD4go
# jrAB+nqtycVil1k6Tx+0CkSdAwy2WTrE8JX3Tx67U2MchaqRFAlxo7CefxxDsNyw
# S4hEgmwOqVJgjEwIZ94OJRA09mHUTWk+N1sDI6D9eqEbDo8kMedO6SteLcQxDSgd
# 0MN9ZCml5AhO/4KkfFYYv6Dw6WKfRwWQ6zBrGFZXtwA4ZWKkXU6GTV9mRpLkwyx9
# 8jQa2mFnfp20mM3wLrXH4otcvudSWBxhZKFpa4fPsZm4tdWUcLQLN/aJ4QIDAQAB
# o0YwRDAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMwHQYDVR0O
# BBYEFCzKOkuJnFmW6dcSvtP/6aIYa7JgMA0GCSqGSIb3DQEBCwUAA4IBAQA4Dn50
# ItRJx6Z7TNzfUrOTzgISel++VqEw2bFet+UF1uv7MO5B9HQPlstla+uQCn7/5NIy
# 5yfpdBLDG1shD+XpXLF6l71UkzA++R6tCJvJCVsPT8ZliF01ln/TYN0p5/+7NmB6
# VBzu5cClyMvjJ4AuiLd7LaLF5vl7h4fnHCuo6vq2hwTfRNaqYaTzGOHsayfpoK5P
# OKSm1AEU5EWTgH9n+H08LGPEey8VIT/k28VLLW1RpUv+f1Dpsz7kRRV+LypHgokq
# 7bIUTLUWnuP+9Xk1BxNlxuzRV6Bk/bTwK4WFuqPoLcSv92LVHocqZs+cUOobSomX
# n/ipIUI07dxmiXsOMIIFjTCCBHWgAwIBAgIQDpsYjvnQLefv21DiCEAYWjANBgkq
# hkiG9w0BAQwFADBlMQswCQYDVQQGEwJVUzEVMBMGA1UEChMMRGlnaUNlcnQgSW5j
# MRkwFwYDVQQLExB3d3cuZGlnaWNlcnQuY29tMSQwIgYDVQQDExtEaWdpQ2VydCBB
# c3N1cmVkIElEIFJvb3QgQ0EwHhcNMjIwODAxMDAwMDAwWhcNMzExMTA5MjM1OTU5
# WjBiMQswCQYDVQQGEwJVUzEVMBMGA1UEChMMRGlnaUNlcnQgSW5jMRkwFwYDVQQL
# ExB3d3cuZGlnaWNlcnQuY29tMSEwHwYDVQQDExhEaWdpQ2VydCBUcnVzdGVkIFJv
# b3QgRzQwggIiMA0GCSqGSIb3DQEBAQUAA4ICDwAwggIKAoICAQC/5pBzaN675F1K
# PDAiMGkz7MKnJS7JIT3yithZwuEppz1Yq3aaza57G4QNxDAf8xukOBbrVsaXbR2r
# snnyyhHS5F/WBTxSD1Ifxp4VpX6+n6lXFllVcq9ok3DCsrp1mWpzMpTREEQQLt+C
# 8weE5nQ7bXHiLQwb7iDVySAdYyktzuxeTsiT+CFhmzTrBcZe7FsavOvJz82sNEBf
# sXpm7nfISKhmV1efVFiODCu3T6cw2Vbuyntd463JT17lNecxy9qTXtyOj4DatpGY
# QJB5w3jHtrHEtWoYOAMQjdjUN6QuBX2I9YI+EJFwq1WCQTLX2wRzKm6RAXwhTNS8
# rhsDdV14Ztk6MUSaM0C/CNdaSaTC5qmgZ92kJ7yhTzm1EVgX9yRcRo9k98FpiHaY
# dj1ZXUJ2h4mXaXpI8OCiEhtmmnTK3kse5w5jrubU75KSOp493ADkRSWJtppEGSt+
# wJS00mFt6zPZxd9LBADMfRyVw4/3IbKyEbe7f/LVjHAsQWCqsWMYRJUadmJ+9oCw
# ++hkpjPRiQfhvbfmQ6QYuKZ3AeEPlAwhHbJUKSWJbOUOUlFHdL4mrLZBdd56rF+N
# P8m800ERElvlEFDrMcXKchYiCd98THU/Y+whX8QgUWtvsauGi0/C1kVfnSD8oR7F
# wI+isX4KJpn15GkvmB0t9dmpsh3lGwIDAQABo4IBOjCCATYwDwYDVR0TAQH/BAUw
# AwEB/zAdBgNVHQ4EFgQU7NfjgtJxXWRM3y5nP+e6mK4cD08wHwYDVR0jBBgwFoAU
# Reuir/SSy4IxLVGLp6chnfNtyA8wDgYDVR0PAQH/BAQDAgGGMHkGCCsGAQUFBwEB
# BG0wazAkBggrBgEFBQcwAYYYaHR0cDovL29jc3AuZGlnaWNlcnQuY29tMEMGCCsG
# AQUFBzAChjdodHRwOi8vY2FjZXJ0cy5kaWdpY2VydC5jb20vRGlnaUNlcnRBc3N1
# cmVkSURSb290Q0EuY3J0MEUGA1UdHwQ+MDwwOqA4oDaGNGh0dHA6Ly9jcmwzLmRp
# Z2ljZXJ0LmNvbS9EaWdpQ2VydEFzc3VyZWRJRFJvb3RDQS5jcmwwEQYDVR0gBAow
# CDAGBgRVHSAAMA0GCSqGSIb3DQEBDAUAA4IBAQBwoL9DXFXnOF+go3QbPbYW1/e/
# Vwe9mqyhhyzshV6pGrsi+IcaaVQi7aSId229GhT0E0p6Ly23OO/0/4C5+KH38nLe
# JLxSA8hO0Cre+i1Wz/n096wwepqLsl7Uz9FDRJtDIeuWcqFItJnLnU+nBgMTdydE
# 1Od/6Fmo8L8vC6bp8jQ87PcDx4eo0kxAGTVGamlUsLihVo7spNU96LHc/RzY9Hda
# XFSMb++hUD38dglohJ9vytsgjTVgHAIDyyCwrFigDkBjxZgiwbJZ9VVrzyerbHbO
# byMt9H5xaiNrIv8SuFQtJ37YOtnwtoeW/VvRXKwYw02fc7cBqZ9Xql4o4rmUMIIG
# tDCCBJygAwIBAgIQDcesVwX/IZkuQEMiDDpJhjANBgkqhkiG9w0BAQsFADBiMQsw
# CQYDVQQGEwJVUzEVMBMGA1UEChMMRGlnaUNlcnQgSW5jMRkwFwYDVQQLExB3d3cu
# ZGlnaWNlcnQuY29tMSEwHwYDVQQDExhEaWdpQ2VydCBUcnVzdGVkIFJvb3QgRzQw
# HhcNMjUwNTA3MDAwMDAwWhcNMzgwMTE0MjM1OTU5WjBpMQswCQYDVQQGEwJVUzEX
# MBUGA1UEChMORGlnaUNlcnQsIEluYy4xQTA/BgNVBAMTOERpZ2lDZXJ0IFRydXN0
# ZWQgRzQgVGltZVN0YW1waW5nIFJTQTQwOTYgU0hBMjU2IDIwMjUgQ0ExMIICIjAN
# BgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEAtHgx0wqYQXK+PEbAHKx126NGaHS0
# URedTa2NDZS1mZaDLFTtQ2oRjzUXMmxCqvkbsDpz4aH+qbxeLho8I6jY3xL1IusL
# opuW2qftJYJaDNs1+JH7Z+QdSKWM06qchUP+AbdJgMQB3h2DZ0Mal5kYp77jYMVQ
# XSZH++0trj6Ao+xh/AS7sQRuQL37QXbDhAktVJMQbzIBHYJBYgzWIjk8eDrYhXDE
# pKk7RdoX0M980EpLtlrNyHw0Xm+nt5pnYJU3Gmq6bNMI1I7Gb5IBZK4ivbVCiZv7
# PNBYqHEpNVWC2ZQ8BbfnFRQVESYOszFI2Wv82wnJRfN20VRS3hpLgIR4hjzL0hpo
# YGk81coWJ+KdPvMvaB0WkE/2qHxJ0ucS638ZxqU14lDnki7CcoKCz6eum5A19WZQ
# HkqUJfdkDjHkccpL6uoG8pbF0LJAQQZxst7VvwDDjAmSFTUms+wV/FbWBqi7fTJn
# jq3hj0XbQcd8hjj/q8d6ylgxCZSKi17yVp2NL+cnT6Toy+rN+nM8M7LnLqCrO2JP
# 3oW//1sfuZDKiDEb1AQ8es9Xr/u6bDTnYCTKIsDq1BtmXUqEG1NqzJKS4kOmxkYp
# 2WyODi7vQTCBZtVFJfVZ3j7OgWmnhFr4yUozZtqgPrHRVHhGNKlYzyjlroPxul+b
# gIspzOwbtmsgY1MCAwEAAaOCAV0wggFZMBIGA1UdEwEB/wQIMAYBAf8CAQAwHQYD
# VR0OBBYEFO9vU0rp5AZ8esrikFb2L9RJ7MtOMB8GA1UdIwQYMBaAFOzX44LScV1k
# TN8uZz/nupiuHA9PMA4GA1UdDwEB/wQEAwIBhjATBgNVHSUEDDAKBggrBgEFBQcD
# CDB3BggrBgEFBQcBAQRrMGkwJAYIKwYBBQUHMAGGGGh0dHA6Ly9vY3NwLmRpZ2lj
# ZXJ0LmNvbTBBBggrBgEFBQcwAoY1aHR0cDovL2NhY2VydHMuZGlnaWNlcnQuY29t
# L0RpZ2lDZXJ0VHJ1c3RlZFJvb3RHNC5jcnQwQwYDVR0fBDwwOjA4oDagNIYyaHR0
# cDovL2NybDMuZGlnaWNlcnQuY29tL0RpZ2lDZXJ0VHJ1c3RlZFJvb3RHNC5jcmww
# IAYDVR0gBBkwFzAIBgZngQwBBAIwCwYJYIZIAYb9bAcBMA0GCSqGSIb3DQEBCwUA
# A4ICAQAXzvsWgBz+Bz0RdnEwvb4LyLU0pn/N0IfFiBowf0/Dm1wGc/Do7oVMY2mh
# XZXjDNJQa8j00DNqhCT3t+s8G0iP5kvN2n7Jd2E4/iEIUBO41P5F448rSYJ59Ib6
# 1eoalhnd6ywFLerycvZTAz40y8S4F3/a+Z1jEMK/DMm/axFSgoR8n6c3nuZB9BfB
# wAQYK9FHaoq2e26MHvVY9gCDA/JYsq7pGdogP8HRtrYfctSLANEBfHU16r3J05qX
# 3kId+ZOczgj5kjatVB+NdADVZKON/gnZruMvNYY2o1f4MXRJDMdTSlOLh0HCn2cQ
# LwQCqjFbqrXuvTPSegOOzr4EWj7PtspIHBldNE2K9i697cvaiIo2p61Ed2p8xMJb
# 82Yosn0z4y25xUbI7GIN/TpVfHIqQ6Ku/qjTY6hc3hsXMrS+U0yy+GWqAXam4ToW
# d2UQ1KYT70kZjE4YtL8Pbzg0c1ugMZyZZd/BdHLiRu7hAWE6bTEm4XYRkA6Tl4KS
# FLFk43esaUeqGkH/wyW4N7OigizwJWeukcyIPbAvjSabnf7+Pu0VrFgoiovRDiyx
# 3zEdmcif/sYQsfch28bZeUz2rtY/9TCA6TD8dC3JE3rYkrhLULy7Dc90G6e8Blqm
# yIjlgp2+VqsS9/wQD7yFylIz0scmbKvFoW2jNrbM1pD2T7m3XDCCBu0wggTVoAMC
# AQICEAqA7xhLjfEFgtHEdqeVdGgwDQYJKoZIhvcNAQELBQAwaTELMAkGA1UEBhMC
# VVMxFzAVBgNVBAoTDkRpZ2lDZXJ0LCBJbmMuMUEwPwYDVQQDEzhEaWdpQ2VydCBU
# cnVzdGVkIEc0IFRpbWVTdGFtcGluZyBSU0E0MDk2IFNIQTI1NiAyMDI1IENBMTAe
# Fw0yNTA2MDQwMDAwMDBaFw0zNjA5MDMyMzU5NTlaMGMxCzAJBgNVBAYTAlVTMRcw
# FQYDVQQKEw5EaWdpQ2VydCwgSW5jLjE7MDkGA1UEAxMyRGlnaUNlcnQgU0hBMjU2
# IFJTQTQwOTYgVGltZXN0YW1wIFJlc3BvbmRlciAyMDI1IDEwggIiMA0GCSqGSIb3
# DQEBAQUAA4ICDwAwggIKAoICAQDQRqwtEsae0OquYFazK1e6b1H/hnAKAd/KN8wZ
# QjBjMqiZ3xTWcfsLwOvRxUwXcGx8AUjni6bz52fGTfr6PHRNv6T7zsf1Y/E3IU8k
# gNkeECqVQ+3bzWYesFtkepErvUSbf+EIYLkrLKd6qJnuzK8Vcn0DvbDMemQFoxQ2
# Dsw4vEjoT1FpS54dNApZfKY61HAldytxNM89PZXUP/5wWWURK+IfxiOg8W9lKMqz
# dIo7VA1R0V3Zp3DjjANwqAf4lEkTlCDQ0/fKJLKLkzGBTpx6EYevvOi7XOc4zyh1
# uSqgr6UnbksIcFJqLbkIXIPbcNmA98Oskkkrvt6lPAw/p4oDSRZreiwB7x9ykrjS
# 6GS3NR39iTTFS+ENTqW8m6THuOmHHjQNC3zbJ6nJ6SXiLSvw4Smz8U07hqF+8CTX
# aETkVWz0dVVZw7knh1WZXOLHgDvundrAtuvz0D3T+dYaNcwafsVCGZKUhQPL1naF
# KBy1p6llN3QgshRta6Eq4B40h5avMcpi54wm0i2ePZD5pPIssoszQyF4//3DoK2O
# 65Uck5Wggn8O2klETsJ7u8xEehGifgJYi+6I03UuT1j7FnrqVrOzaQoVJOeeStPe
# ldYRNMmSF3voIgMFtNGh86w3ISHNm0IaadCKCkUe2LnwJKa8TIlwCUNVwppwn4D3
# /Pt5pwIDAQABo4IBlTCCAZEwDAYDVR0TAQH/BAIwADAdBgNVHQ4EFgQU5Dv88jHt
# /f3X85FxYxlQQ89hjOgwHwYDVR0jBBgwFoAU729TSunkBnx6yuKQVvYv1Ensy04w
# DgYDVR0PAQH/BAQDAgeAMBYGA1UdJQEB/wQMMAoGCCsGAQUFBwMIMIGVBggrBgEF
# BQcBAQSBiDCBhTAkBggrBgEFBQcwAYYYaHR0cDovL29jc3AuZGlnaWNlcnQuY29t
# MF0GCCsGAQUFBzAChlFodHRwOi8vY2FjZXJ0cy5kaWdpY2VydC5jb20vRGlnaUNl
# cnRUcnVzdGVkRzRUaW1lU3RhbXBpbmdSU0E0MDk2U0hBMjU2MjAyNUNBMS5jcnQw
# XwYDVR0fBFgwVjBUoFKgUIZOaHR0cDovL2NybDMuZGlnaWNlcnQuY29tL0RpZ2lD
# ZXJ0VHJ1c3RlZEc0VGltZVN0YW1waW5nUlNBNDA5NlNIQTI1NjIwMjVDQTEuY3Js
# MCAGA1UdIAQZMBcwCAYGZ4EMAQQCMAsGCWCGSAGG/WwHATANBgkqhkiG9w0BAQsF
# AAOCAgEAZSqt8RwnBLmuYEHs0QhEnmNAciH45PYiT9s1i6UKtW+FERp8FgXRGQ/Y
# AavXzWjZhY+hIfP2JkQ38U+wtJPBVBajYfrbIYG+Dui4I4PCvHpQuPqFgqp1PzC/
# ZRX4pvP/ciZmUnthfAEP1HShTrY+2DE5qjzvZs7JIIgt0GCFD9ktx0LxxtRQ7vll
# KluHWiKk6FxRPyUPxAAYH2Vy1lNM4kzekd8oEARzFAWgeW3az2xejEWLNN4eKGxD
# J8WDl/FQUSntbjZ80FU3i54tpx5F/0Kr15zW/mJAxZMVBrTE2oi0fcI8VMbtoRAm
# aaslNXdCG1+lqvP4FbrQ6IwSBXkZagHLhFU9HCrG/syTRLLhAezu/3Lr00GrJzPQ
# FnCEH1Y58678IgmfORBPC1JKkYaEt2OdDh4GmO0/5cHelAK2/gTlQJINqDr6Jfwy
# YHXSd+V08X1JUPvB4ILfJdmL+66Gp3CSBXG6IwXMZUXBhtCyIaehr0XkBoDIGMUG
# 1dUtwq1qmcwbdUfcSYCn+OwncVUXf53VJUNOaMWMts0VlRYxe5nK+At+DI96HAlX
# HAL5SlfYxJ7La54i71McVWRP66bW+yERNpbJCjyCYG2j+bdpxo/1Cy4uPcU3AWVP
# Grbn5PhDBf3Froguzzhk++ami+r3Qrx5bIbY3TVzgiFI7Gq3zWcxggUXMIIFEwIB
# ATA7MCcxJTAjBgNVBAMMHENsZWFyUGFnZUZpbGUgU2NyaXB0IFNpZ25pbmcCEDqH
# 9IiKEwqZTVNI2Mpl4n0wDQYJYIZIAWUDBAIBBQCggYQwGAYKKwYBBAGCNwIBDDEK
# MAigAoAAoQKAADAZBgkqhkiG9w0BCQMxDAYKKwYBBAGCNwIBBDAcBgorBgEEAYI3
# AgELMQ4wDAYKKwYBBAGCNwIBFTAvBgkqhkiG9w0BCQQxIgQgsgi0Df5ptS4xNE29
# cW6FQCQ570tSC1jZgqT3+MEF/DcwDQYJKoZIhvcNAQEBBQAEggEAON9zFOML+hdA
# tIP0VBV7ff2QpZmAKnRS2p3VMP/DEoh9JVtcSG/xU10AHAxfpq1gnzLVsua4l7nD
# 1KHwE/WwkufWduuPovkXPzVSqUIymwg1/KoM3t5GlO8ggDFA3MKXVTzp5tvd5guJ
# l7ReJ271nvFLpQ7AFyjibkzHykcZ8CX2ea20KqQYnOdtKhqrfwnWxijpL6E6ekGV
# sQAlTKJGMLeg07uAINabKgYJzCspuAjvYL0ikkEt3PYW08iu5HHxRqOgUR/1NJuY
# rr0mMxQ5NwaZ0jz7yILXesUid97rTqO8qmdOU/ukXM1BmLlTkIwTnnIIN+aosRjv
# +ndrBPb3aqGCAyYwggMiBgkqhkiG9w0BCQYxggMTMIIDDwIBATB9MGkxCzAJBgNV
# BAYTAlVTMRcwFQYDVQQKEw5EaWdpQ2VydCwgSW5jLjFBMD8GA1UEAxM4RGlnaUNl
# cnQgVHJ1c3RlZCBHNCBUaW1lU3RhbXBpbmcgUlNBNDA5NiBTSEEyNTYgMjAyNSBD
# QTECEAqA7xhLjfEFgtHEdqeVdGgwDQYJYIZIAWUDBAIBBQCgaTAYBgkqhkiG9w0B
# CQMxCwYJKoZIhvcNAQcBMBwGCSqGSIb3DQEJBTEPFw0yNjAyMDEwMDUzMjlaMC8G
# CSqGSIb3DQEJBDEiBCAp/YZutDWVdXsPIYtRVHj2qrWY//SainFAX/IE9SqIeDAN
# BgkqhkiG9w0BAQEFAASCAgDLTI8OsPusykouosMmUiYC6EoJWpdZjoCfUCq3v36P
# 4YdUncYnYsQbAQNLFqZHrtioAzfOuNYGHpggg3t1UdpdWR8siBVj5D1wb9pRSOdk
# MY7/HOhhmiqX9iQ3qhjcGe0VIdUFmLVB7e47e4scRB4eU4el2rhKFuYRYIgGMcHa
# DY+wG7RW+FLgzwwBpLWcUwAOse8vLnPZ9Sl2RoEm5A++Z/qbuZuEiKJklX0RP8Ok
# CeDnq9KI6tB+N0jhbhTrS+kOIshIgyu9ZiLZzwp3iWmuQxWQlCGmhTx4A0AX6fl/
# /XL7EHg09qj6p4ijXD8KL6GsxBbvqirswN5f9VKj8kcFaQwmPOk75UsTAGn8V01a
# 1pHPnCBtwjiQ9QDniYGg7kNnXbV5Zm7b7HMsJSN++4c2CGmbKNP8VQUOrpLtQyR5
# Q7Tq3BarvQtEd4J14BmsgzdTsLqzbCv7KiBlcgZqZR4rqlkMSw9PjQ2pC80z/FKG
# NzP2y7asSzEqBQ6VukXi302f4p1M/Qy4G6rkmvekwLhIof+RbQgq2nHCzGFcnklK
# iS4MvGo3VcychdnUwMgEENceE3k6CLaxghgsJVpESGuzQZk5dZ3x5n7zD7Q0R7qt
# Y2d+GnTeSoyb9ZJkkn9AUPJYBrOfPeaqx980Ie+zDCfhVXsiQKP8SH4lPgYJ9ucm
# rg==
# SIG # End signature block
