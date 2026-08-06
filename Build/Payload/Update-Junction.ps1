# ==========================================================
# CONFIGURATION
# ==========================================================
$BaseDir     = "C:\ProgramData\ClearPageFile"
$VersionsDir = Join-Path $BaseDir "Versions"
$CurrentLink = Join-Path $BaseDir "Current"

# ==========================================================
# ENSURE EVENT SOURCE EXISTS (SAFE CHECK)
# ==========================================================
if (-not [System.Diagnostics.EventLog]::SourceExists("ClearPageFile")) {
    New-EventLog -LogName Application -Source "ClearPageFile"
}

# ==========================================================
# INITIAL SETUP
# ==========================================================
$initialSetup = $false

if (-not (Test-Path $BaseDir)) {
    New-Item -ItemType Directory -Path $BaseDir -Force | Out-Null
    $initialSetup = $true
}

if (-not (Test-Path $VersionsDir)) {
    New-Item -ItemType Directory -Path $VersionsDir -Force | Out-Null
    $initialSetup = $true

    Write-EventLog `
        -LogName Application `
        -Source "ClearPageFile" `
        -EntryType Information `
        -EventId 2000 `
        -Message "Versions directory created."
}

# ==========================================================
# INITIAL SETUP EXIT (NO VERSION CHECKS)
# ==========================================================
if ($initialSetup) {
    Write-EventLog `
        -LogName Application `
        -Source "ClearPageFile" `
        -EntryType Information `
        -EventId 2003 `
        -Message "Initial setup completed. Waiting for first version deployment."

    return
}

# ==========================================================
# FIND LATEST VERSION (SILENT IF NONE)
# ==========================================================
$latestVersion = Get-ChildItem $VersionsDir -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending |
    Select-Object -First 1

# No versions yet → silent exit
if (-not $latestVersion) {
    return
}

$targetPath = $latestVersion.FullName

# ==========================================================
# VERIFY SIGNATURES
# ==========================================================
Get-ChildItem $targetPath -Filter *.ps1 -ErrorAction Stop | ForEach-Object {
    if ((Get-AuthenticodeSignature $_).Status -ne 'Valid') {
        Write-EventLog `
            -LogName Application `
            -Source "ClearPageFile" `
            -EntryType Error `
            -EventId 4001 `
            -Message "Invalid signature detected in $($_.Name)"
        exit 1
    }
}

# ==========================================================
# UPDATE JUNCTION ATOMICALLY
# ==========================================================
if (Test-Path $CurrentLink) {
    cmd /c rmdir "$CurrentLink" 2>$null
}

cmd /c mklink /J "$CurrentLink" "$targetPath" | Out-Null

# ==========================================================
# SUCCESS EVENT
# ==========================================================
Write-EventLog `
    -LogName Application `
    -Source "ClearPageFile" `
    -EntryType Information `
    -EventId 2001 `
    -Message "Current junction updated to version $($latestVersion.Name)"

# SIG # Begin signature block
# MIIHMgYJKoZIhvcNAQcCoIIHIzCCBx8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUgFfjsWTtsrYI3HTXiybKmJ+j
# QO+gggQ2MIIEMjCCApqgAwIBAgIQFczrxLVXKZBIaj0QZ7vM1TANBgkqhkiG9w0B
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
# MAwGCisGAQQBgjcCARUwIwYJKoZIhvcNAQkEMRYEFPLQnAxcyqbl60X7v+YpVC2H
# al/UMA0GCSqGSIb3DQEBAQUABIIBgJIdNA2ng2M7hX29LhsjIf9DtGgnn9VcihE7
# RhLd3Ux1C79rLtv6BM7aVibowEK8pZwhhsC6q5gMDh+R2Jk1VwYYHWFq43K2psWY
# LxqmBnmbcbPDwAWEnTczB6PwHzU8MgsJP46gIb7DMl+vqC1V/o1wkkQcrZMqLl00
# QWzMyqFqfEYE4h6ClNDgXzMfRbH0DXC/aEIjGa0RAvpqtup9bANRqhyGfs11sDp9
# HqMu3kNb9z4H9rHIE0+q3sLdCVuVocVjOcdrv5qlQUBPWxtPtnOW4wxXk8W1yCMc
# OGFAhEK6e19sDJIj1ObmFeSUzzJ3aLUpW8Mwq2/UBf2BZrPszTlI8Hqs8IlVjz2B
# hqzXhnkw39qOxD/YAMIPT5X/gsPPKyr14q2+gR9Ufh5pP4lILw/iKDnbWLgeYtga
# 7zjnFBOYg+EjbnfKvpHZDFHb0n4GKDecvDt8/4fmUJ+25HVeBnoPNNprGYp2MSCo
# pSnTh1/vdcliVld+4B6IALht2x1WnA==
# SIG # End signature block
