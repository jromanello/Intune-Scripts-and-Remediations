<#
.SYNOPSIS
    Detects if Windows Defender antivirus signatures are older than the allowed threshold.
.DESCRIPTION
    Checks the native Defender WMI/CIM status via Get-MpComputerStatus.
    Evaluates 'AntivirusSignatureAge' against a 1-day threshold.
    Gracefully handles passive/inactive mode when 3rd-party AV/EDR (e.g. CrowdStrike Falcon) is present.
    
    Exit 0 = Compliant (Signatures <= 1 day old, or Defender in passive mode with 3rd-party AV)
    Exit 1 = Non-Compliant (Signatures > 1 day old, or Defender service unexpectedly inactive)
#>

$maxAgeDays = 1

try {
    # Check for third-party registered AV/EDR (e.g., CrowdStrike Falcon)
    $thirdPartyAV = Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue |
        Where-Object { $_.displayName -notlike "*Windows Defender*" -and $_.displayName -notlike "*Microsoft Defender*" }

    $mpStatus = Get-MpComputerStatus -ErrorAction SilentlyContinue

    # If Get-MpComputerStatus failed or returned null
    if ($null -eq $mpStatus) {
        if ($thirdPartyAV) {
            $avNames = ($thirdPartyAV | Select-Object -ExpandProperty displayName) -join ', '
            Write-Output "Compliant: Defender inactive; managed by registered 3rd-party security solution [$avNames]."
            exit 0
        }
        Write-Output "NonCompliant: Windows Defender status cannot be retrieved and no 3rd-party AV is registered."
        exit 1
    }

    $sigAge = $mpStatus.AntivirusSignatureAge
    $sigVersion = $mpStatus.AntivirusSignatureVersion
    $amEnabled = $mpStatus.AMServiceEnabled
    $avEnabled = $mpStatus.AntivirusEnabled
    $passiveMode = $mpStatus.PassiveMode

    # Check for Sentinel Value (65535) or Inactive/Disabled Engine
    if ($sigAge -eq 65535 -or -not $amEnabled -or -not $avEnabled -or [string]::IsNullOrWhiteSpace($sigVersion)) {
        if ($thirdPartyAV -or $passiveMode) {
            $avNames = if ($thirdPartyAV) { ($thirdPartyAV | Select-Object -ExpandProperty displayName) -join ', ' } else { "Passive Mode" }
            Write-Output "Compliant: Defender is in passive/SxS mode; primary security managed by [$avNames]."
            exit 0
        } else {
            Write-Output "NonCompliant: Defender service is inactive or uninitialized (Age: $sigAge, AMServiceEnabled: $amEnabled). Service restart required."
            exit 1
        }
    }

    # Standard Signature Age Check
    if ($sigAge -gt $maxAgeDays) {
        Write-Output "NonCompliant: Defender signatures are $sigAge day(s) old (Threshold: > $maxAgeDays day). Current Version: $sigVersion"
        exit 1
    } else {
        Write-Output "Compliant: Defender signatures are current ($sigAge day(s) old, Version: $sigVersion)."
        exit 0
    }
} catch {
    Write-Output "Detection Error: $($_.Exception.Message)"
    exit 1
}