function New-BuildInfoJson {
    param(
        [Parameter(Mandatory=$true)]
        [string]$OutputPath,

        [Parameter(Mandatory=$true)]
        [psobject]$BuildConfig,

        [Parameter(Mandatory=$true)]
        [string]$BuildConfiguration,

        [string]$GitCommit,
        [string]$WiXVersion,

        [Parameter(Mandatory=$true)]
        [string]$PowerShellVersion,

        [Parameter(Mandatory=$true)]
        [string]$BuildMachineName
    )

    $version = if ($BuildConfig.version) {
        "{0}.{1}.{2}" -f $BuildConfig.version.major, $BuildConfig.version.minor, $BuildConfig.version.patch
    }
    else {
        "0.0.0"
    }

    $metadata = [PSCustomObject]@{
        ProductName        = $BuildConfig.project.name
        Version            = $version
        BuildTimestampUtc  = (Get-Date).ToUniversalTime().ToString('o')
        GitCommit          = $GitCommit
        BuildConfiguration = $BuildConfiguration
        PowerShellVersion  = $PowerShellVersion
        WiXVersion         = $WiXVersion
        BuildMachineName   = $BuildMachineName
    }

    $directory = Split-Path -Parent $OutputPath
    if (-not (Test-Path -Path $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $metadata | ConvertTo-Json -Depth 4 | Set-Content -Path $OutputPath -Encoding utf8

    $artifact = Get-Item -Path $OutputPath
    Write-BuildLog "Generated build metadata: $OutputPath"
    Write-BuildLog "build-info.json size: $($artifact.Length) bytes"

    return $OutputPath
}

function New-BuildChecksums {
    param(
        [Parameter(Mandatory=$true)]
        [string]$OutputDirectory,

        [string[]]$ArtifactPatterns = @(
            "*.msi",
            "*.sig",
            "build-info.json"
        )
    )

    if (-not (Test-Path -Path $OutputDirectory)) {
        throw "Output directory missing: $OutputDirectory"
    }

    $hashLines = @()
    $filesToHash = @()
    foreach ($pattern in $ArtifactPatterns) {
        $filesToHash += Get-ChildItem -Path (Join-Path $OutputDirectory $pattern) -File -ErrorAction SilentlyContinue
    }

    if (-not $filesToHash) {
        throw "No distributable artifacts found to hash in $OutputDirectory"
    }

    foreach ($file in $filesToHash | Sort-Object Name) {
        if ($file.Name -ieq 'SHA256SUMS.txt') {
            continue
        }

        $hash = Get-FileHash -Path $file.FullName -Algorithm SHA256
        $hashLines += "{0}  {1}" -f $hash.Hash, $file.Name
        Write-BuildLog "Computed SHA256 for $($file.Name): $($file.Length) bytes"
    }

    $checksumPath = Join-Path $OutputDirectory 'SHA256SUMS.txt'
    $hashLines | Set-Content -Path $checksumPath -Encoding utf8

    $checksumFile = Get-Item -Path $checksumPath
    Write-BuildLog "Generated checksum manifest: $checksumPath"
    Write-BuildLog "SHA256SUMS.txt size: $($checksumFile.Length) bytes"

    return $checksumPath
}

function New-BuildReleasePackage {
    param(
        [Parameter(Mandatory=$true)]
        [string]$SourcePath,

        [Parameter(Mandatory=$true)]
        [string]$ReleasePath,

        [string[]]$ArtifactPatterns = @(
            "*.msi",
            "*.sig",
            "SHA256SUMS.txt",
            "build-info.json"
        )
    )

    if (-not (Test-Path -Path $SourcePath)) {
        throw "Source path missing: $SourcePath"
    }

    if (-not (Test-Path -Path $ReleasePath)) {
        New-Item -Path $ReleasePath -ItemType Directory -Force | Out-Null
    }

    $publishedArtifacts = @()
    foreach ($pattern in $ArtifactPatterns) {
        $matches = Get-ChildItem -Path (Join-Path $SourcePath $pattern) -File -ErrorAction SilentlyContinue
        foreach ($file in $matches) {
            Copy-Item -Path $file.FullName -Destination $ReleasePath -Force
            $publishedArtifacts += $file.Name
            Write-BuildLog "Copied release artifact: $($file.Name) ($($file.Length) bytes)"
        }
    }

    if ($publishedArtifacts.Count -gt 0) {
        Write-BuildLog "Release packaging completed. Published artifacts: $($publishedArtifacts -join ', ')"
    }
    else {
        Write-BuildLog "Release packaging completed with no matched artifacts." -Level 'Warning'
    }

    Write-BuildLog "Excluded source files, installer sources, payload scripts, and development assets from release packaging."

    return $publishedArtifacts
}

function Get-BuildReleaseManifest {
    param(
        [Parameter(Mandatory=$true)]
        [string]$ReleasePath
    )

    if (-not (Test-Path -Path $ReleasePath)) {
        throw "Release path missing: $ReleasePath"
    }

    Get-ChildItem -Path $ReleasePath -File | Select-Object FullName, Length, LastWriteTime
}

Export-ModuleMember -Function @(
    'New-BuildInfoJson'
    'New-BuildChecksums'
    'New-BuildReleasePackage'
    'Get-BuildReleaseManifest'
)
