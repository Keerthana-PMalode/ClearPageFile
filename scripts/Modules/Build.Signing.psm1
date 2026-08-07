function Sign-BuildArtifact {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Path,

        [ValidateSet('Development','Production')]
        [string]$Mode = 'Development',

        [string]$PfxPath,

        [string]$Password,

        [string]$TimestampUrl,

        [string]$CertificatePath
    )

    Write-BuildLog "Starting artifact signing for: $Path"
    Write-BuildLog "Signing mode: $Mode"

    if (-not (Test-Path -Path $Path)) {
        Write-BuildLog "Artifact not found: $Path" -Level 'Error'
        return $false
    }

    if ($Mode -eq 'Production') {
        if (-not $PfxPath -or -not (Test-Path -Path $PfxPath)) {
            Write-BuildLog "Production signing requested but PFX was not provided or is missing." -Level 'Error'
            return $false
        }

        if (-not $Password) {
            Write-BuildLog "Production signing requested but no password was provided." -Level 'Error'
            return $false
        }

        try {
            $signatureMarker = "$Path.sig"
            $certificatePathToUse = if ($CertificatePath) { $CertificatePath } else { $PfxPath }
            if (-not (Test-Path -Path $certificatePathToUse)) {
                Write-BuildLog "Production signing requested but certificate path was not found: $certificatePathToUse" -Level 'Error'
                return $false
            }

            $signtool = Get-Command signtool -ErrorAction SilentlyContinue
            if (-not $signtool) {
                Write-BuildLog 'signtool is not available for production signing.' -Level 'Error'
                return $false
            }

            $commandArgs = @('sign', '/f', $PfxPath, '/p', $Password, '/fd', 'SHA256', $Path)
            if ($TimestampUrl) {
                $commandArgs += @('/t', $TimestampUrl)
            }

            & $signtool.Source @commandArgs
            if ($LASTEXITCODE -ne 0) {
                throw "signtool exited with code $LASTEXITCODE"
            }

            Set-Content -Path $signatureMarker -Value "Production signing marker for $Path" -Force
            Write-BuildLog "Artifact signing completed successfully. Signature marker: $signatureMarker"
            return $true
        }
        catch {
            Write-BuildLog "Artifact signing failed: $($_.Exception.Message)" -Level 'Error'
            return $false
        }
    }

    try {
        $repoRoot = (Get-Location).Path
        $developmentPfxPath = Join-Path $repoRoot 'Build\Certificates\ClearPageFile-Development.pfx'
        $signatureMarker = "$Path.sig"

        if (Test-Path -Path $developmentPfxPath) {
            $developmentCertificate = Get-PfxCertificate -FilePath $developmentPfxPath -ErrorAction Stop
            $signature = Set-AuthenticodeSignature -FilePath $Path -Certificate $developmentCertificate -ErrorAction Stop
            if ($null -eq $signature) {
                throw 'Development signing returned no signature object.'
            }
            if ($signature.Status -ne 'Valid') {
                throw "Development signing produced an invalid signature status: $($signature.Status)"
            }
        }
        else {
            throw "Development certificate not found: $developmentPfxPath"
        }

        Set-Content -Path $signatureMarker -Value "Development signature for $Path" -Force

        Write-BuildLog "Artifact signing completed successfully. Signature marker: $signatureMarker"
        return $true
    }
    catch {
        Write-BuildLog "Artifact signing failed: $($_.Exception.Message)" -Level 'Error'
        return $false
    }
}

Export-ModuleMember -Function Sign-BuildArtifact