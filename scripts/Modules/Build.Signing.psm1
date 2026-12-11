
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
        Write-BuildLog 'An RFC 3161 timestamp URL is required.' -Level 'Error'
        return $false
    }

    $signTool = Get-Command signtool.exe -ErrorAction SilentlyContinue

    if (-not $signTool) {
        Write-BuildLog 'signtool.exe was not found on PATH.' -Level 'Error'
        return $false
    }

    try {
        if ($Mode -eq 'Production') {

            if ([string]::IsNullOrWhiteSpace($PfxPath) -or
                -not (Test-Path -LiteralPath $PfxPath -PathType Leaf)) {
                throw 'Production signing PFX was not found.'
            }

            if ([string]::IsNullOrWhiteSpace($Password)) {
                throw 'Production signing PFX password was not supplied.'
            }

            $signArguments = @(
                'sign',
                '/fd', 'SHA256',
                '/f', $PfxPath,
                '/p', $Password,
                '/tr', $TimestampUrl,
                '/td', 'SHA256',
                $Path
            )

        }
        else {

            # Resolve development certificate thumbprint.
            if ([string]::IsNullOrWhiteSpace($DevelopmentThumbprint)) {
                $DevelopmentThumbprint = $env:SIGNING_CERT_THUMBPRINT
            }

            if ([string]::IsNullOrWhiteSpace($DevelopmentThumbprint)) {
                throw 'Development certificate thumbprint is not configured.'
            }

            $DevelopmentThumbprint = $DevelopmentThumbprint.Replace(' ', '').ToUpperInvariant()

            $certificate = Get-ChildItem `
                -Path "Cert:\CurrentUser\My\$DevelopmentThumbprint" `
                -ErrorAction SilentlyContinue

            if (-not $certificate) {
                throw "Development certificate '$DevelopmentThumbprint' was not found."
            }

            if (-not $certificate.HasPrivateKey) {
                throw 'Development certificate does not contain a private key.'
            }

            # Validate expected thumbprint.
            if (-not [string]::IsNullOrWhiteSpace($ExpectedThumbprint)) {
                $expected = $ExpectedThumbprint.Replace(' ', '').ToUpperInvariant()

                if ($certificate.Thumbprint -ne $expected) {
                    throw 'Development certificate thumbprint does not match expected thumbprint.'
                }
            }

            $ExpectedThumbprint = $certificate.Thumbprint

            $signArguments = @(
                'sign',
                '/sha1', $DevelopmentThumbprint,
                '/fd', 'SHA256',
                '/tr', $TimestampUrl,
                '/td', 'SHA256',
                $Path
            )
        }

        # Sign artifact.
        & $signTool.Source @signArguments | Out-Host

        if ($LASTEXITCODE -ne 0) {
            throw "signtool.exe signing failed with exit code $LASTEXITCODE."
        }

        # Verify signature.
        & $signTool.Source verify '/pa' '/tw' '/v' $Path | Out-Host

        if ($LASTEXITCODE -ne 0) {
            throw "signtool.exe verification failed with exit code $LASTEXITCODE."
        }

        $signature = Get-AuthenticodeSignature -FilePath $Path -ErrorAction Stop

        if ($signature.Status -ne 'Valid') {
            Write-BuildLog "Signature status: $($signature.Status)" -Level 'Warning'
            Write-BuildLog "Signature message: $($signature.StatusMessage)" -Level 'Warning'
        }

        if ($signature.Status -ne 'Valid') {
            throw "Artifact signature is not valid. Status: $($signature.Status). Message: $($signature.StatusMessage)"
        }

        if ($signature.SignerCertificate.Thumbprint -ne $ExpectedThumbprint) {
            throw 'Unexpected signing certificate.'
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
