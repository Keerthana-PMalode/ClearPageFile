function Sign-BuildArtifact {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [ValidateSet('Development', 'Production')]
        [string]$Mode = 'Development',

        [string]$PfxPath,

        [string]$Password,

        [string]$TimestampUrl,

        [string]$DevelopmentThumbprint,

        [string]$ExpectedThumbprint
    )

    Write-BuildLog "Signing target: $Path"
    Write-BuildLog "Signing mode: $Mode"

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Write-BuildLog "Signing target was not found: $Path" -Level 'Error'
        return $false
    }

    if ([string]::IsNullOrWhiteSpace($TimestampUrl)) {
        Write-BuildLog 'An RFC 3161 timestamp URL is required for artifact signing.' -Level 'Error'
        return $false
    }

    $signTool = Get-Command signtool.exe -ErrorAction SilentlyContinue
    if (-not $signTool) {
        Write-BuildLog 'signtool.exe was not found on PATH.' -Level 'Error'
        return $false
    }

    try {
        & $signTool.Source sign '/?'
        if ($LASTEXITCODE -ne 0) {
            throw "signtool.exe validation failed with exit code $LASTEXITCODE."
        }

        if ($Mode -eq 'Production') {
            if ([string]::IsNullOrWhiteSpace($PfxPath) -or -not (Test-Path -LiteralPath $PfxPath -PathType Leaf)) {
                throw 'Production signing requested but the restored PFX was not found.'
            }

            if ([string]::IsNullOrWhiteSpace($Password)) {
                throw 'Production signing requested but no PFX password was supplied.'
            }

            $signArguments = @(
                'sign', '/fd', 'SHA256', '/f', $PfxPath, '/p', $Password,
                '/tr', $TimestampUrl, '/td', 'SHA256', $Path
            )
        }
        else {
            if ([string]::IsNullOrWhiteSpace($DevelopmentThumbprint)) {
                throw 'Development signing requires a configured certificate thumbprint.'
            }

            $certificate = Get-ChildItem -Path "Cert:\CurrentUser\My\$DevelopmentThumbprint" -ErrorAction SilentlyContinue
            if (-not $certificate -or -not $certificate.HasPrivateKey) {
                throw "Development signing certificate '$DevelopmentThumbprint' was not found in Cert:\CurrentUser\My or has no private key."
            }

            $signArguments = @(
                'sign', '/sha1', $DevelopmentThumbprint, '/fd', 'SHA256',
                '/tr', $TimestampUrl, '/td', 'SHA256', $Path
            )
        }

        & $signTool.Source @signArguments
        if ($LASTEXITCODE -ne 0) {
            throw "signtool.exe failed with exit code $LASTEXITCODE."
        }

        & $signTool.Source verify '/pa' '/tw' '/v' $Path
        if ($LASTEXITCODE -ne 0) {
            throw "signtool.exe verification failed with exit code $LASTEXITCODE."
        }

        $signature = Get-AuthenticodeSignature -FilePath $Path -ErrorAction Stop
        if ($signature.Status -ne 'Valid') {
            throw "Invalid Authenticode signature: $($signature.Status)."
        }

        if ([string]::IsNullOrWhiteSpace($ExpectedThumbprint)) {
            throw "Expected signing certificate thumbprint is not configured."
        }

        if ($signature.SignerCertificate.Thumbprint -ne $ExpectedThumbprint) {
            throw "Unexpected signing certificate."
        }

        Write-BuildLog "Artifact signing and verification completed: $Path"
        return $true
    }
    catch {
        Write-BuildLog "Artifact signing failed: $($_.Exception.Message)" -Level 'Error'
        return $false
    }
}

Export-ModuleMember -Function Sign-BuildArtifact
