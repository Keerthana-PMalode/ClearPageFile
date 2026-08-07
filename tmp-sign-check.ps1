$cert = Get-PfxCertificate -FilePath .\Build\Certificates\ClearPageFile-Development.pfx -ErrorAction Stop
Write-Host $cert.Subject
Write-Host $cert.Thumbprint
$sig = Set-AuthenticodeSignature -FilePath .\tests\Test-SigningSupport.ps1 -Certificate $cert -ErrorAction SilentlyContinue
if ($null -ne $sig) {
    Write-Host $sig.Status
    Write-Host $sig.SignerCertificate.Thumbprint
}
else {
    Write-Host 'no-signature'
}
