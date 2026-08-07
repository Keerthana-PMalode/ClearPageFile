function Build-WixInstaller {
    param(
        [Parameter(Mandatory=$true)]
        [string]$SourcePath,

        [Parameter(Mandatory=$true)]
        [string]$OutputPath,

        [switch]$Simulate
    )

    Write-BuildLog "Starting WiX installer build. Source: $SourcePath Output: $OutputPath"
    $buildMode = if ($Simulate) { 'Simulated' } else { 'Real' }
    Write-BuildLog "Build mode: $buildMode"

    if (-not (Test-Path -Path $SourcePath)) {
        Write-BuildLog "WiX source file not found: $SourcePath" -Level 'Error'
        return $false
    }

    $outputDirectory = Split-Path -Parent $OutputPath
    if (-not (Test-Path -Path $outputDirectory)) {
        New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
    }

    if ($Simulate) {
        Write-BuildLog "Simulated WiX build enabled. Creating placeholder MSI."

        try {
            if (-not (Test-Path -Path $OutputPath)) {
                New-Item -Path $OutputPath -ItemType File -Force | Out-Null
            }

            Write-BuildLog "Simulated WiX build completed successfully. Output: $OutputPath"
            return $true
        }
        catch {
            Write-BuildLog "Simulated WiX build failed: $($_.Exception.Message)" -Level 'Error'
            return $false
        }
    }

    $command = 'wix'
    $workingDirectory = Split-Path -Parent $SourcePath
    $arguments = @('build', "`"$SourcePath`"", '-o', "`"$OutputPath`"")
    $commandLine = "$command $($arguments -join ' ')"

    Write-BuildLog "Current working directory: $(Get-Location)"
    Write-BuildLog "WiX working directory: $workingDirectory"
    Write-BuildLog "Executing WiX command: $commandLine"

    try {
        $processInfo = New-Object System.Diagnostics.ProcessStartInfo
        $processInfo.FileName = $command
        $processInfo.Arguments = $arguments -join ' '
        $processInfo.RedirectStandardOutput = $true
        $processInfo.RedirectStandardError = $true
        $processInfo.UseShellExecute = $false
        $processInfo.CreateNoWindow = $true
        $processInfo.WorkingDirectory = $workingDirectory

        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $processInfo
        $process.Start() | Out-Null

        $stdOut = $process.StandardOutput.ReadToEnd()
        $stdErr = $process.StandardError.ReadToEnd()

        $process.WaitForExit()

        if ($stdOut) {
            Write-BuildLog "WiX stdout: $stdOut"
        }

        if ($stdErr) {
            Write-BuildLog "WiX stderr: $stdErr"
        }

        if ($process.ExitCode -ne 0) {
            throw "WiX build failed with exit code $($process.ExitCode)"
        }
    }
    catch {
        Write-BuildLog "WiX build failed: $($_.Exception.Message)" -Level 'Error'
        return $false
    }

    if (-not (Test-Path -Path $OutputPath)) {
        Write-BuildLog "WiX did not produce expected output: $OutputPath" -Level 'Error'
        return $false
    }

    $fileInfo = Get-Item -Path $OutputPath
    if ($fileInfo.Length -le 0) {
        Write-BuildLog "Output MSI has invalid size: $($fileInfo.Length) bytes" -Level 'Error'
        return $false
    }

    Write-BuildLog "WiX installer build completed successfully. Output: $OutputPath Size: $($fileInfo.Length) bytes"
    return $true
}

Export-ModuleMember -Function Build-WixInstaller