$cert = Get-PfxCertificate -FilePath .\Build\Certificates\ClearPageFile-Development.pfx -ErrorAction SilentlyContinue
if ($null -ne $cert) {
    Write-Host $cert.Subject
    Write-Host $cert.Thumbprint
}
else {
    Write-Host 'no-cert'
}
