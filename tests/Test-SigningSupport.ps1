[CmdletBinding()]
param(
    [string]$MsiPath
)

$modulePath = Join-Path $PSScriptRoot '..\scripts\Modules\Build.Signing.psm1'
$loggingModulePath = Join-Path $PSScriptRoot '..\scripts\Modules\Build.Logging.psm1'
Import-Module $loggingModulePath -Force
Import-Module $modulePath -Force

$testFailures = @()
$testResults = @()

function Assert-True {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Condition,

        [Parameter(Mandatory = $true)]
        [string]$Message
    )

    if ($null -eq $Condition -or $Condition -isnot [bool] -or -not $Condition) {
        throw $Message
    }
}

function New-TestArtifact {
    param([string]$Name)

    $artifactPath = Join-Path $env:TEMP $Name
    $sourceMsi = $MsiPath
    if (-not $sourceMsi) {
        $sourceMsi = Join-Path $PSScriptRoot '..\dist\ClearPageFile.msi'
    }
    if (-not (Test-Path -Path $sourceMsi)) {
        throw "A built MSI is required for signing validation: $sourceMsi"
    }

    Copy-Item -Path $sourceMsi -Destination $artifactPath -Force
    return $artifactPath
}

function Remove-TestArtifact {
    param([string]$Path)

    if ($Path -and (Test-Path -Path $Path)) {
        Remove-Item -Path $Path -Force
    }
}

try {
    $buildConfig = Get-Content -Path (Join-Path $PSScriptRoot '..\build.json') -Raw | ConvertFrom-Json
    $timestampUrl = $buildConfig.signing.timestampUrl
    $developmentThumbprint = $buildConfig.signing.developmentThumbprint
    $signTool = Get-Command signtool.exe -ErrorAction SilentlyContinue
    Assert-True -Condition ($null -ne $signTool) -Message 'signtool.exe must be available on PATH for signing validation.'

    $missingPfxPath = Join-Path $env:TEMP 'missing-production.pfx'
    $missingArtifact = New-TestArtifact -Name 'clearpagefile-missing-signing-test.msi'

    try {
        $result = Sign-BuildArtifact -Path $missingArtifact -Mode 'Production' -PfxPath $missingPfxPath -Password 'secret' -TimestampUrl $timestampUrl
        Assert-True -Condition ($result -eq $false) -Message 'Missing production certificate should cause the helper to return false.'
        Write-Host 'PASS  Missing production certificate handled correctly'
        $testResults += 'PASS  Missing production certificate handled correctly'
    }
    catch {
        $testFailures += "Missing production certificate scenario failed: $($_.Exception.Message)"
        throw $_
    }
    finally {
        Remove-TestArtifact -Path $missingArtifact
    }

    $developmentCertificatePath = Join-Path $PSScriptRoot '..\Build\Certificates\ClearPageFile-Development.cer'
    Assert-True -Condition (Test-Path -Path $developmentCertificatePath) -Message 'Development certificate not found.'

	$developmentArtifact = New-TestArtifact -Name 'clearpagefile-development-signing-test.msi'

	try {
    	$developmentResult = Sign-BuildArtifact `
        	-Path $developmentArtifact `
       	 	-Mode 'Development' `
        	-TimestampUrl $timestampUrl `
        	-DevelopmentThumbprint $developmentThumbprint `
        	-ExpectedThumbprint $developmentThumbprint

    	Assert-True `
        	-Condition ($developmentResult -is [bool] -and $developmentResult) `
        	-Message 'Development signing should succeed.'

    	# Verify Authenticode signature.
    	$signature = Get-AuthenticodeSignature `
        	-FilePath $developmentArtifact `
        	-ErrorAction Stop

    	if (-not $signature.SignerCertificate) {
        	throw 'Development signature does not contain a signer certificate.'
    	}

    	Assert-True `
        	-Condition ($signature.Status -eq 'Valid') `
        	-Message "Development signing produced an invalid signature: $($signature.Status)"

    	# Load expected public development certificate.
    	$developmentCertificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
        	$developmentCertificatePath
    	)

    	# Normalize thumbprints.
    	$actualThumbprint = $signature.SignerCertificate.Thumbprint.Trim().Replace(' ', '').ToUpperInvariant()

    	$expectedCertificateThumbprint = $developmentCertificate.Thumbprint.Trim().Replace(' ', '').ToUpperInvariant()

    	$configuredThumbprint = $developmentThumbprint

    	if ([string]::IsNullOrWhiteSpace($configuredThumbprint)) {
       		$configuredThumbprint = $env:SIGNING_CERT_THUMBPRINT
    	}

    	$configuredThumbprint = $configuredThumbprint.Trim().Replace(' ', '').ToUpperInvariant()

    	Write-Host '=================================='
    	Write-Host 'DEVELOPMENT SIGNING VALIDATION'
    	Write-Host '=================================='
    	Write-Host "Configured thumbprint: $configuredThumbprint"
    	Write-Host "Actual signer thumbprint: $actualThumbprint"
    	Write-Host "Repository certificate thumbprint: $expectedCertificateThumbprint"

    	Assert-True `
        	-Condition ($actualThumbprint -eq $configuredThumbprint) `
        	-Message "Actual signer does not match configured development thumbprint. Actual: $actualThumbprint; Configured: $configuredThumbprint."

    	Assert-True `
        	-Condition ($actualThumbprint -eq $expectedCertificateThumbprint) `
        	-Message "Development signing certificate does not match repository certificate. Actual: $actualThumbprint; Expected: $expectedCertificateThumbprint."

   		Write-Host "Development signer: $($signature.SignerCertificate.Subject)"
    	Write-Host 'PASS  Development signing succeeded'

    	$testResults += 'PASS  Development signing succeeded'
	}
	catch {
    	$testFailures += "Development signing scenario failed: $($_.Exception.Message)"
    	throw $_
	}
	finally {
    	Start-Sleep -Milliseconds 500
    	Remove-TestArtifact -Path $developmentArtifact
	}

    $pfxPath = $env:CLEARPAGEFILE_PFX_PATH
    $pfxPassword = $env:CLEARPAGEFILE_PFX_PASSWORD
    if ($pfxPath -and $pfxPassword -and (Test-Path -Path $pfxPath)) {
        $productionArtifact = New-TestArtifact -Name 'clearpagefile-production-signing-test.msi'

        try {
            $productionResult = Sign-BuildArtifact -Path $productionArtifact -Mode 'Production' -PfxPath $pfxPath -Password $pfxPassword -TimestampUrl $timestampUrl -ExpectedThumbprint $buildConfig.signing.productionThumbprint
            Assert-True -Condition ($productionResult -eq $true) -Message 'Production signing should succeed when provided with a valid PFX.'

            $productionSignature = Get-AuthenticodeSignature -FilePath $productionArtifact -ErrorAction Stop
            Assert-True -Condition ($productionSignature.Status -eq 'Valid') -Message 'Production signing should produce a valid Authenticode signature.'

            Write-Host 'PASS  Production signing succeeded'
            $testResults += 'PASS  Production signing succeeded'
        }
        catch {
            $testFailures += "Production signing scenario failed: $($_.Exception.Message)"
            throw $_
        }
        finally {
            Remove-TestArtifact -Path $productionArtifact
        }
    }
    else {
        Write-Host 'SKIP  Production signing (no GitHub secrets configured)'
        $testResults += 'SKIP  Production signing (no GitHub secrets configured)'
    }
}
catch {
    Write-Error $_
    exit 1
}

Write-Host ''

if ($testFailures.Count -gt 0) {
    Write-Host 'Overall Result: FAILED' -ForegroundColor Red

    foreach ($failure in $testFailures) {
        Write-Host "FAIL: $failure" -ForegroundColor Red
    }

    exit 1
}

Write-Host 'Overall Result: PASS' -ForegroundColor Green

foreach ($result in $testResults) {
    Write-Host $result
}

exit 0

# SIG # Begin signature block
# MIIHMgYJKoZIhvcNAQcCoIIHIzCCBx8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUj2pK6d3qRfDPZ+0M/w5vdj6I
# eT6gggQ2MIIEMjCCApqgAwIBAgIQFczrxLVXKZBIaj0QZ7vM1TANBgkqhkiG9w0B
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
# MAwGCisGAQQBgjcCARUwIwYJKoZIhvcNAQkEMRYEFKSVzh1/v9oRO9L6UgQIttgc
# NGQOMA0GCSqGSIb3DQEBAQUABIIBgKkwbDzbinWUFtbXZUfq+A3quU7A9ql6zmPU
# AlVy7ztCu2I7JMAcf9TO1XsdPaJs6VMtyvclG2Wsd6Bqecn8xnd6QP46JU0WuuGK
# qZbx+7jNm3woVCIwE/sb7S/qz7WvzJ0U6GWdSOiVlnrdwb9D6laXSspnr2XxeO9Q
# E6NMDRRucQNFHv0yC23Dnp0yBx0VLuNgV1xJ/gL2jteebY/p45ssTAuyx8hI3+qr
# MN0hUQmwke9qBNdm2qDx6OUYYRmVjhTB1tyC3CgVGywexe4L6Sogj5gDcLJB21Z5
# ZDFbHv4H/FmMKQpF3zhsAVERaFOJO09vEC5qc20vSQqe/ZH1MAJb2AmYfPHYUeR5
# ak1Mq6sSfp+vYBC5RzmTveN83mJF2r+ZxOoXvQkhk0b+TPvXOjTOKFSBeM2ujBtA
# 1dEeghOUYceb4XprK0zAGTcL4xwXVMBQQWPtGZxZfkkubVl9VwZDwiVbvKxTfUNB
# 5onkteNAL3WbkYqW+7yOiHIrwemXzg==
# SIG # End signature block
