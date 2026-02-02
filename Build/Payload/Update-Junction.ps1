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
