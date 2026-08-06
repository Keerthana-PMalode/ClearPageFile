function Test-BuildOutput {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Path
    )

    Write-BuildLog "Starting build output verification for: $Path"

    if (-not (Test-Path -Path $Path)) {
        Write-BuildLog "Build output path not found: $Path" -Level 'Error'
        return $false
    }

    $requiredArtifacts = @(
        "ClearPageFile.msi",
        "ClearPageFile.msi.sig",
        "build-info.json",
        "SHA256SUMS.txt"
    )

    foreach ($artifact in $requiredArtifacts) {
        $artifactPath = Join-Path $Path $artifact
        if (-not (Test-Path -Path $artifactPath)) {
            Write-BuildLog "Required artifact missing: $artifactPath" -Level 'Error'
            return $false
        }

        $item = Get-Item -Path $artifactPath
        if ($item.Length -le 0) {
            Write-BuildLog "Required artifact has invalid size: $artifactPath ($($item.Length) bytes)" -Level 'Error'
            return $false
        }

        Write-BuildLog "Verified artifact: $artifactPath ($($item.Length) bytes)"
    }

    Write-BuildLog "Build output verification completed successfully. All required artifacts present and valid."
    return $true
}

Export-ModuleMember -Function Test-BuildOutput