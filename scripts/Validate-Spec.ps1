Import-Module powershell-yaml

$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$specPath = Join-Path $scriptPath "..\spec"

try {
    Import-Module powershell-yaml -ErrorAction Stop

    $registry = Get-Content "$specPath/requirement-registry.yaml" -Raw |
        ConvertFrom-Yaml

    $rtm = Get-Content "$specPath/rtm.yaml" -Raw |
        ConvertFrom-Yaml

    $summary = Get-Content "$specPath/namespace-summary.yaml" -Raw |
        ConvertFrom-Yaml
}
catch {
    Write-Host "SPEC VALIDATION FAILED: Unable to load YAML files" -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}


$errors = @()


#
# Check 1:
# Registry count matches summary
#

$registryCount =
    $registry.requirements.Count

if ($registryCount -ne $summary.total_requirements)
{
    $errors +=
    "Requirement count mismatch. Registry=$registryCount Summary=$($summary.total_requirements)"
}


#
# Check 2:
# Registry identifiers unique
#

$duplicateRegistryIds =
$registry.requirements |
Group-Object id |
Where-Object {$_.Count -gt 1}


foreach($item in $duplicateRegistryIds)
{
    $errors +=
    "Duplicate Registry Identifier: $($item.Name)"
}


#
# Check 3:
# RTM identifiers unique
#

$duplicateRTMIds =
$rtm.requirements |
Group-Object id |
Where-Object {$_.Count -gt 1}


foreach($item in $duplicateRTMIds)
{
    $errors +=
    "Duplicate RTM Identifier: $($item.Name)"
}


#
# Check 4:
# Registry -> RTM coverage
#

foreach($req in $registry.requirements)
{
    $match =
    $rtm.requirements |
    Where-Object {$_.id -eq $req.id}


    if(!$match)
    {
        $errors +=
        "Missing RTM entry: $($req.id)"
    }
}


#
# Check 5:
# RTM -> Registry coverage
#

foreach($entry in $rtm.requirements)
{
    $match =
    $registry.requirements |
    Where-Object {$_.id -eq $entry.id}


    if(!$match)
    {
        $errors +=
        "RTM entry not registered: $($entry.id)"
    }
}


#
# Result
#

if($errors.Count -gt 0)
{
    Write-Host "SPEC VALIDATION FAILED" -ForegroundColor Red

    $errors | ForEach-Object {
        Write-Host $_
    }

    exit 1
}
else
{
    Write-Host "SPEC VALIDATION PASSED" -ForegroundColor Green
    exit 0
}