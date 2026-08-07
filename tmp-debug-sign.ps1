$artifact = Join-Path $env:TEMP 'clearpagefile-helper-debug.bin'
Set-Content -Path $artifact -Value 'test artifact' -Force
Import-Module .\scripts\Modules\Build.Logging.psm1 -Force
Import-Module .\scripts\Modules\Build.Signing.psm1 -Force
$result = Sign-BuildArtifact -Path $artifact -Mode 'Development'
Write-Host "RESULT=$result"
if (Test-Path $artifact) { Write-Host 'artifact-present' }
if (Test-Path "$artifact.sig") { Write-Host 'sig-present' }
$signature = Get-AuthenticodeSignature -FilePath $artifact -ErrorAction SilentlyContinue
if ($signature) { Write-Host $signature.Status }
