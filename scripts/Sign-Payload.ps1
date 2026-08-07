<#
.SYNOPSIS
    Signs a build artifact using the configured signing mode.
#>

[CmdletBinding()]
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

$Root = Split-Path -Parent $PSScriptRoot
Import-Module "$PSScriptRoot\Modules\Build.Logging.psm1" -Force
Import-Module "$PSScriptRoot\Modules\Build.Signing.psm1" -Force

Initialize-BuildLogging -LogPath (Join-Path $Root 'logs')

$result = Sign-BuildArtifact -Path $Path -Mode $Mode -PfxPath $PfxPath -Password $Password -TimestampUrl $TimestampUrl -CertificatePath $CertificatePath
if (-not $result) {
    throw "Signing failed for $Path"
}

Write-BuildLog "Signing completed successfully for $Path"
