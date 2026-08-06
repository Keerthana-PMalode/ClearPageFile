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
# MIIHMgYJKoZIhvcNAQcCoIIHIzCCBx8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUzHhA+SP5G6N9gAbpktp0XSMQ
# ok+gggQ2MIIEMjCCApqgAwIBAgIQFczrxLVXKZBIaj0QZ7vM1TANBgkqhkiG9w0B
# AQsFADAxMS8wLQYDVQQDDCZDbGVhclBhZ2VGaWxlIERldmVsb3BtZW50IENvZGUg
# U2lnbmluZzAeFw0yNjA3MjUxMjI5MjhaFw0yOTA3MjUxMjM5MjhaMDExLzAtBgNV
# BAMMJkNsZWFyUGFnZUZpbGUgRGV2ZWxvcG1lbnQgQ29kZSBTaWduaW5nMIIBojAN
# BgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEA12ecqFEo+91IEKBK7f8ZYa4Spma0
# QAyHQOg1peG/Wi8E37YTYOopbAnlCm7q5xKHJzDN+Tojgw+Vy2D6iCp6CLxW9z2q
# piHVKdkz19boPvgLUCLLxGezn0dhPW3v/ljpvdyhqWXCaM5eF3RWfmJgspqt7N6A
# wCW2z6XGV1h/wYzZTAGMQP7fsCHjEk3cx+fblEdjAFW8PrEQsopCcy8RkzrMuFGC
# COWUMwA3E9T7WCDxOgBQ39SYhy0/wFpaEAFMKc47arPdW/yAkjEwA4hP0eL3kYfX
# 26g8Zy84TXL3iusElM1eWSEmPHdONscoZJpzfwBuR8M6XQ1MSy0fM+XX38Hp4Qjg
# 5RbleaMm3yM4FvcCobIKRnUJbCHeMxTALLlNSaZUPslXNHPM5bIMjh5PmqftKthm
# 4dL5tdE/lsKdX4dd3X/RBqU2/egkCgCwP85AS0dK1C04z5IjFrsdFQgTCYGApjv6
# B3kQHdhBdYon2PKK0GccRB4w2bOIm1AD/OJVAgMBAAGjRjBEMA4GA1UdDwEB/wQE
# AwIHgDATBgNVHSUEDDAKBggrBgEFBQcDAzAdBgNVHQ4EFgQUKfM0L7eVujjlQODD
# 51F9XfowS7gwDQYJKoZIhvcNAQELBQADggGBAC1a4jX0i60Aps+lXqX99S6RDDK5
# /QyOH4LmZXo5pm9zMPhrJ2pozlj3EqV9od3oI/sGxZqQkYrQuWuD2QqINeSqSlgO
# q+cGvQMRfZvsBssYvZi3NLOx7NZPe37Faaj/u52mjig/EowZmp+tgET1YAXpeScF
# EmM7usjHybyTjSkohCl974CdaW7ydocL+D8CPfFt3NxPbKHCyCfTj4kYlIgfp8ys
# hARDQ+lyXvsZxqQ8TZDyjxRwraUXcLqQ6Bmh/K0AbbqvzSlX0iJ4NFoSfWrkkuk9
# wFV0ajvXtybqQKM0KasrNZEvIpOJ/BQwJZB5V6WNss9FpsZ/ySMiBwFzR0AGLsNi
# iL7qiDZpF3fdDIdUvfLoomoO+HRePy+Nie5sHemHlWr7YZrf9ImbonJGD3Ptt9n2
# kUCWlez2MAoO3Ln76/XFZ4X0IR7tMRSCa4U9gLNa5Z0A9rSrQUaswyHv1Cj2oNcD
# O8c+tXVT62oLimaO0DP3i0iwDTloLlmiIsulCjGCAmYwggJiAgEBMEUwMTEvMC0G
# A1UEAwwmQ2xlYXJQYWdlRmlsZSBEZXZlbG9wbWVudCBDb2RlIFNpZ25pbmcCEBXM
# 68S1VymQSGo9EGe7zNUwCQYFKw4DAhoFAKB4MBgGCisGAQQBgjcCAQwxCjAIoAKA
# AKECgAAwGQYJKoZIhvcNAQkDMQwGCisGAQQBgjcCAQQwHAYKKwYBBAGCNwIBCzEO
# MAwGCisGAQQBgjcCARUwIwYJKoZIhvcNAQkEMRYEFBlb9+IZyxBQXBTtHveN2uZL
# nULBMA0GCSqGSIb3DQEBAQUABIIBgLA9Z/u/eaqYdhO2ScCNWBE0Ze1zopz6GA4i
# yLKha3KYpIlZDc5cksiy3GT0iODlnE2UkaUM+YmI290tgGcvyC3qdAPXMNjfaiYX
# KSwt3MJcot4OdcMIPuHiaEKJxxE4V8LNSSNgOyo7f+ek5K3LcIrCoXim9H8vfGE1
# C4dx+uREsEwNeDn/oML2nWeep6L34A+8b/vEEk2SIWh8quX1k4YCKyzEJP7m8Qxc
# hthMjBo9TY5o/f65YjvYgPA75aHnh9ayA91SLxqwdoJP2zyVsYWyz4mP4SYMXdK/
# x+TarRE26oz4mVtL3r9HMNveR3UyRZGRUCMnFQYjbALRgFZ+u2Iq16hYL7az+qXU
# mZrkRaNabdLzIPU0+KCyqeebxBZ0Pv9DYX/hANhGepMybKVqRwZIH+2A+XAy3kNl
# PPbinU8w1/ujnQFLim2efsCM/5OqVRo3VuJPuDDlAKc0sNZeuKWfZ0NxPRXaLPIF
# wsMJ1NCd8am4ZKg48ik1F9ZU4EmRcw==
# SIG # End signature block
