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
# MIIFsAYJKoZIhvcNAQcCoIIFoTCCBZ0CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCCuoZGQgDk+wNey
# DoZuJkaYQjqYRpNSPsjVRsbYBGStRqCCAxwwggMYMIICAKADAgECAhAj2IQzmbR3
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
# IM6eEGTfHgOze4DN0GgmQFUDF/A/WluVVcUqLQ1CgE/tMA0GCSqGSIb3DQEBAQUA
# BIIBAHEwhfIbvk7zWZyf9VloCMrVziWdodtshlzgJ1kZ9YYdKqyJSkQgMipbojG+
# nXnw3PGNCZBFD9faaBY1WIOq99/eu9fWVK4PPt5PuXqoOxvYFnT9aYdSFrwj2pkp
# IT4d+KTXMaKSUn9WRlG6lZoNna3jJ4Aa5Vx9OzPxgxxvOPmQpN548x4xSbNur6p1
# L9aEN1PMii6Hq7Q17HOGKI21Ee/uGEQdI4ruaZE3/vZBRXxsSguK5Ac7HG62HTm4
# zQvft0XaYsNNMIOXGTSqM3tTtZBnW4XRuWAPnA0tDPgLTU9+/9OAQO7Oq1S1MyPY
# gak9rmES3wtWuCx4T2Ml5lczvLc=
# SIG # End signature block
