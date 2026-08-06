function Initialize-BuildLogging {
    param(
        [string]$LogPath,
        [string]$ConfigPath = $null,
        [ValidateSet('Trace','Debug','Information','Warning','Error','Critical')] [string]$MinimumLevel = 'Information'
    )

    $script:BuildLogging_MinimumLevel = $MinimumLevel
    $script:BuildLogging_FileEnabled = $true

    $scriptRoot = Split-Path -Parent $PSScriptRoot
    $projectRoot = Split-Path -Parent $scriptRoot

    if (-not $LogPath) {
        if (-not $ConfigPath) {
            $ConfigPath = Join-Path $projectRoot 'build.json'
        }

        if (Test-Path $ConfigPath) {
            try {
                $config = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json
                if ($null -ne $config.paths.logs) {
                    $LogPath = Join-Path $projectRoot $config.paths.logs
                }

                if ($null -ne $config.logging.file -and -not $config.logging.file) {
                    $script:BuildLogging_FileEnabled = $false
                }
            }
            catch {
                throw "Failed to load build configuration for logging: $($_.Exception.Message)"
            }
        }
    }

    if (-not $LogPath) {
        $LogPath = Join-Path $projectRoot 'logs'
    }

    if (-not (Test-Path -Path $LogPath)) {
        New-Item -ItemType Directory -Path $LogPath -Force | Out-Null
    }

    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $script:BuildLogging_LogFile = Join-Path $LogPath "build-$timestamp.log"
    $script:BuildLogging_LogPath = $LogPath

    $initialMessage = "Build logging initialized. Log file: $script:BuildLogging_LogFile"
    Write-BuildLog -Message $initialMessage -Level 'Information'
}

function Write-BuildLog {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,

        [ValidateSet('Trace','Debug','Information','Warning','Error','Critical')]
        [string]$Level = 'Information'
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $formattedMessage = "[$timestamp] [$Level] $Message"

    Write-Host $formattedMessage

    if ($script:BuildLogging_FileEnabled -and $null -ne $script:BuildLogging_LogFile) {
        try {
            Add-Content -Path $script:BuildLogging_LogFile -Value $formattedMessage
        }
        catch {
            Write-Host "[BUILD] [Warning] Failed to write to log file: $($_.Exception.Message)"
        }
    }
}

Export-ModuleMember -Function *