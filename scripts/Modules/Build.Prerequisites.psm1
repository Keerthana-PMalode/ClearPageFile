function Test-BuildPrerequisites {

    Write-Host "Checking prerequisites"

    if($PSVersionTable.PSVersion.Major -lt 5)
    {
        throw "PowerShell 5 or higher required"
    }

    return $true
}


Export-ModuleMember -Function Test-BuildPrerequisites