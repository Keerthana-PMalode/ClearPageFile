function Get-BuildVersion {
    param(
        [string]$Path
    )

    if (-not $Path) {
        $Path = Join-Path (Split-Path -Parent $PSScriptRoot) 'build.json'
    }

    if (-not (Test-Path -Path $Path)) {
        throw "Configuration file missing: $Path"
    }

    $config = Get-BuildConfiguration -Path $Path
    if (-not $config.version) {
        throw "Version section missing from build configuration."
    }

    $major = [int]$config.version.major
    $minor = [int]$config.version.minor
    $patch = [int]$config.version.patch

    return [PSCustomObject]@{
        Major = $major
        Minor = $minor
        Patch = $patch
        SourcePath = $Path
    }
}

function Get-BuildVersionString {
    param(
        [Parameter(Mandatory=$false)]
        [psobject]$VersionObject
    )

    if ($null -eq $VersionObject) {
        $VersionObject = Get-BuildVersion
    }

    return "{0}.{1}.{2}" -f $VersionObject.Major, $VersionObject.Minor, $VersionObject.Patch
}

function Get-BuildSemanticVersion {
    param(
        [Parameter(Mandatory=$false)]
        [psobject]$VersionObject
    )

    if ($null -eq $VersionObject) {
        $VersionObject = Get-BuildVersion
    }

    return Get-BuildVersionString -VersionObject $VersionObject
}

Export-ModuleMember -Function Get-BuildVersion, Get-BuildVersionString, Get-BuildSemanticVersion
