function Test-BuildArtifactIntegrity {
    param(
        [Parameter(Mandatory=$true)]
        [string]$DistPath,

        [Parameter(Mandatory=$true)]
        [string]$ReleasePath,

        [Parameter(Mandatory=$true)]
        [psobject]$BuildConfig,

        [string]$ExpectedVersion
    )

    $result = [PSCustomObject]@{
        Success = $true
        Errors = @()
        Warnings = @()
        Checks = @()
    }

    $requiredArtifacts = @(
        'ClearPageFile.msi',
        'build-info.json',
        'SHA256SUMS.txt'
    )

    foreach ($artifact in $requiredArtifacts) {
        $artifactPath = Join-Path $ReleasePath $artifact
        if (-not (Test-Path -Path $artifactPath)) {
            $result.Success = $false
            $result.Errors += "Missing artifact: $artifact"
        }
        else {
            $result.Checks += "Found $artifact"
        }
    }

    if ($result.Success) {
        $msiPath = Join-Path $ReleasePath 'ClearPageFile.msi'
        if (Test-Path -Path $msiPath) {
            $msiItem = Get-Item -Path $msiPath
            if ($msiItem.Length -le 0) {
                $result.Success = $false
                $result.Errors += 'MSI artifact is empty.'
            }
            else {
                $result.Checks += "MSI size: $($msiItem.Length) bytes"
            }
        }
    }

    if ($ExpectedVersion) {
        $result.Checks += "Expected version: $ExpectedVersion"

        $buildInfoPath = Join-Path $ReleasePath 'build-info.json'
        if (Test-Path -Path $buildInfoPath) {
            try {
                $metadata = Get-Content -Path $buildInfoPath -Raw | ConvertFrom-Json
                if ($metadata.Version -ne $ExpectedVersion) {
                    $result.Success = $false
                    $result.Errors += "build-info.json version '$($metadata.Version)' does not match expected version '$ExpectedVersion'."
                }
                else {
                    $result.Checks += "build-info.json version matches expected version: $ExpectedVersion"
                }
            }
            catch {
                $result.Success = $false
                $result.Errors += 'Unable to read build-info.json version metadata.'
            }
        }
    }

    if (($BuildConfig.artifacts.generateChecksums -eq $true) -and -not (Test-Path -Path (Join-Path $ReleasePath 'SHA256SUMS.txt'))) {
        $result.Success = $false
        $result.Errors += 'SHA256SUMS.txt is required but was not found.'
    }

    $checksumPath = Join-Path $ReleasePath 'SHA256SUMS.txt'
    if (($BuildConfig.artifacts.generateChecksums -eq $true) -and (Test-Path -LiteralPath $checksumPath)) {
        try {
            $checksumEntries = @{}
            foreach ($line in Get-Content -LiteralPath $checksumPath) {
                if ($line -match '^(?<hash>[A-Fa-f0-9]{64})\s{2}(?<name>.+)$') {
                    $checksumEntries[$Matches.name] = $Matches.hash.ToUpperInvariant()
                }
            }

            foreach ($artifact in @('ClearPageFile.msi', 'build-info.json')) {
                $artifactPath = Join-Path $ReleasePath $artifact
                if (-not $checksumEntries.ContainsKey($artifact)) {
                    $result.Success = $false
                    $result.Errors += "Checksum manifest is missing $artifact."
                    continue
                }

                $actualHash = (Get-FileHash -LiteralPath $artifactPath -Algorithm SHA256).Hash.ToUpperInvariant()
                if ($checksumEntries[$artifact] -ne $actualHash) {
                    $result.Success = $false
                    $result.Errors += "Checksum mismatch for $artifact."
                }
            }
        }
        catch {
            $result.Success = $false
            $result.Errors += "Unable to validate checksum manifest: $($_.Exception.Message)"
        }
    }

    if ($BuildConfig.artifacts.verifySignatures -eq $true) {
        $msiPath = Join-Path $ReleasePath 'ClearPageFile.msi'
        $signature = Get-AuthenticodeSignature -FilePath $msiPath -ErrorAction SilentlyContinue
        if (-not $signature -or $signature.Status -ne 'Valid') {
            $result.Success = $false
            $status = if ($signature) { $signature.Status } else { 'Unavailable' }
            $result.Errors += "MSI Authenticode signature is invalid: $status"
        }
    }

    if (Test-Path -Path (Join-Path $ReleasePath 'build-info.json')) {
        try {
            $null = Get-Content -Path (Join-Path $ReleasePath 'build-info.json') -Raw | ConvertFrom-Json
            $result.Checks += 'build-info.json parsed successfully.'
        }
        catch {
            $result.Success = $false
            $result.Errors += 'build-info.json is not valid JSON.'
        }
    }

    if (Test-Path -Path $ReleasePath) {
        $releaseFiles = Get-ChildItem -Path $ReleasePath -File | Select-Object -ExpandProperty Name
        $result.Checks += "Release files: $($releaseFiles -join ', ')"
    }

    return $result
}

function Test-BuildRelease {
    param(
        [Parameter(Mandatory=$true)]
        [string]$DistPath,

        [Parameter(Mandatory=$true)]
        [string]$ReleasePath,

        [Parameter(Mandatory=$true)]
        [psobject]$BuildConfig,

        [string]$ExpectedVersion
    )

    $result = Test-BuildArtifactIntegrity -DistPath $DistPath -ReleasePath $ReleasePath -BuildConfig $BuildConfig -ExpectedVersion $ExpectedVersion

    if (-not $result.Success) {
        return $result
    }

    $releaseArtifacts = @('ClearPageFile.msi', 'build-info.json', 'SHA256SUMS.txt')
    foreach ($artifact in $releaseArtifacts) {
        $distArtifact = Join-Path $DistPath $artifact
        $releaseArtifact = Join-Path $ReleasePath $artifact
        if (($artifact -eq 'SHA256SUMS.txt') -and -not ($BuildConfig.artifacts.generateChecksums)) {
            continue
        }

        if (-not (Test-Path -Path $releaseArtifact)) {
            $result.Success = $false
            $result.Errors += "Release artifact missing: $artifact"
        }
    }

    return $result
}

Export-ModuleMember -Function Test-BuildRelease, Test-BuildArtifactIntegrity
