# future-proofing
$eventSource = "ClearPageFileTray"

if (-not [System.Diagnostics.EventLog]::SourceExists($eventSource)) {
    New-EventLog -LogName Application -Source $eventSource
}

Write-EventLog `
  -LogName Application `
  -Source $eventSource `
  -EventId 1001 `
  -EntryType Information `
  -Message "Tray application started"

$ErrorActionPreference = 'Stop'
Start-Transcript "C:\ProgramData\ClearPageFile\debug.log"
Write-Host "Tray EXE started"

Start-Sleep -Seconds 3

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$regPath  = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
$regName  = "ClearPageFileAtShutdown"
#$logFile  = "C:\ProgramData\ClearPageFile\ClearPageFile_Tray.log"
$logFile = "$env:LOCALAPPDATA\ClearPageFile_Tray.log"
$script   = $MyInvocation.MyCommand.Path

function Log($msg) {
    Add-Content -Path $logFile -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg"
}

function Get-Status {
    try {
        $v = Get-ItemProperty -Path $regPath -Name $regName -ErrorAction Stop
        return ($v.$regName -eq 1)
    } catch {
        return $false
    }
}

function Toggle-Setting {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "powershell.exe"
    $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -Command `"Set-ItemProperty -Path '$regPath' -Name '$regName' -Value $(if (Get-Status) {0} else {1})`""
    $psi.Verb = "runas"
    $psi.UseShellExecute = $true

    try {
        [System.Diagnostics.Process]::Start($psi) | Out-Null
        Start-Sleep -Seconds 1
        Update-UI
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Administrator approval required.","ClearPageFile")
    }
}

function Update-UI {
    if (Get-Status) {
        $notify.Icon = $iconOn
        $notify.Text = "ClearPageFileAtShutdown: ENABLED"
        Log "Status refreshed: ENABLED"
    } else {
        $notify.Icon = $iconOff
        $notify.Text = "ClearPageFileAtShutdown: DISABLED"
        Log "Status refreshed: DISABLED"
    }
}

# Icons
$iconOn  = [System.Drawing.SystemIcons]::Shield
$iconOff = [System.Drawing.SystemIcons]::Application

# Tray
$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Visible = $true
$notify.ContextMenuStrip = New-Object System.Windows.Forms.ContextMenuStrip

$toggle = $notify.ContextMenuStrip.Items.Add("Toggle")
$toggle.add_Click({ Toggle-Setting })

$exit = $notify.ContextMenuStrip.Items.Add("Exit")
$exit.add_Click({
    $notify.Visible = $false
    Log "Tray exited by user"
    [System.Windows.Forms.Application]::Exit()
})

Log "Tray application started (auto-start enabled)."
Update-UI

[System.Windows.Forms.Application]::Run()

Write-Host "Tray EXE exiting"
Stop-Transcript

# SIG # Begin signature block
# MIIFsAYJKoZIhvcNAQcCoIIFoTCCBZ0CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCCelsACXfL1QjTt
# cKzQu/nDQ4ildlsCXLiCTUCzb5db36CCAxwwggMYMIICAKADAgECAhAj2IQzmbR3
# mknSBlYHymmzMA0GCSqGSIb3DQEBCwUAMCQxIjAgBgNVBAMMGUNsZWFyUGFnZUZp
# bGUgRGV2ZWxvcG1lbnQwHhcNMjYwNzEyMjEwNTUwWhcNMzEwNzEyMjExNTUwWjAk
# MSIwIAYDVQQDDBlDbGVhclBhZ2VGaWxlIERldmVsb3BtZW50MIIBIjANBgkqhkiG
# 9w0BAQEFAAOCAQ8AMIIBCgKCAQEAy1ovTykgRjdVJtnlEHQTLNoxVBXI1xcqJLG5
# a4Wnc6qfuDC/+AeIlhi+Ns9enr/2dHYAn3sg6hpBLXgv8R6nCep+5rc6E5Gx94SW
# /nPyKnuD2Ez9RyZ71/x8TbXjKQL0S7cUBSJ8pgDyRWWEcvg2vDSGA/vd6tq+DBIz
# vUI4rzIvojy/r/qKEO6rDLq7Iooa4MmIcFI5K57jNaku8RTL65T2usvoFglWjNvi
# JxPKrcmGDp5CBiBUz3TI5mx+NptDy9AzumA0c56GPGqnyGDqBanwihwzDuX9Q0fF
# CoOhB4ThLRjroNoKNSwy6rirQ+UD5+0rg+jDM+X3VgGhdIcAvQIDAQABo0YwRDAO
# BgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMwHQYDVR0OBBYEFGrX
# dzP0L2kTb+w3aehIXABZPPYMMA0GCSqGSIb3DQEBCwUAA4IBAQCwLxlrJFzsHFge
# YRNtS8LLFoi7dg00a+g4/tt91JG9Gsx7LwEafL7nS7hyyioUXV2CawxgWI+kuJaH
# VrUNArwPSf3AE4kRjgXX88B4V3S8Nq+kpRCZoaRdlsJqe2ancrPorXfCMVcvxSMt
# /5NiNQL+NQO8c1xWwzIOL54yr6MU6YnouuxvSFAVYV2pNmU0JllNWkW7hQcvJZhH
# 0d6VvOqrseEaHc0yrXbBiiVSx3aR/RETVw4k1Df8zdhr4DMM/WvdysaXfH0rmtty
# aWutIIKQ48R/ahaF8u+Go4zoNcQoqS9XSbmhWxnnLsAMYOEACV76SMHV0TwvvYJz
# qGvLmjxXMYIB6jCCAeYCAQEwODAkMSIwIAYDVQQDDBlDbGVhclBhZ2VGaWxlIERl
# dmVsb3BtZW50AhAj2IQzmbR3mknSBlYHymmzMA0GCWCGSAFlAwQCAQUAoIGEMBgG
# CisGAQQBgjcCAQwxCjAIoAKAAKECgAAwGQYJKoZIhvcNAQkDMQwGCisGAQQBgjcC
# AQQwHAYKKwYBBAGCNwIBCzEOMAwGCisGAQQBgjcCARUwLwYJKoZIhvcNAQkEMSIE
# IJvqdC2BZJbJpnSoFnGFVuPdkJY122wTewoACQoqXH15MA0GCSqGSIb3DQEBAQUA
# BIIBAGTuqXy3KcV0Y79yb7w9/ZC3JZJNWOdJVTOzriJuoKl4AY0r/AkW/9r+0nSV
# Z7B0eUtVR4mg27TxsGhS/+/65AEhEaZxFBWyeTzMdG/dGjJ9kg8nR+Syga1CYoT5
# wEq2cRXj9PmmMahNgC2bhRLODdaOKcb58821Om/sYUop8UCp1AhQqR9AukO4t4yT
# +NTtmCs0XOovlUCSza109dM7QsbpK7fGlDsjDDaQmVanCkTsh1CYPADgFwlg4VEe
# VDz0Q+D2pKR98P3jhgJpliWXivGvidTYw+j4gYOTLp1QLy56oS2b6GdMONnIIKJd
# P5lS/9ZdR2nxHquYzLwSxT7q8tc=
# SIG # End signature block
