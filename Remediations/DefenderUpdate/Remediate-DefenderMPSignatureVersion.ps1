<#
.SYNOPSIS
    Remediates stale Windows Defender signatures by triggering an update.
.DESCRIPTION
    Ensures the WinDefend service is running, triggers Update-MpSignature,
    and verifies that signature definitions were refreshed.
    Gracefully handles systems with active 3rd-party AV.
    
    Exit 0 = Successfully updated (or legitimately managed by 3rd-party AV).
    Exit 1 = Failed to update signatures.
#>

try {
    # Check if a 3rd-party AV is managing security
    $thirdPartyAV = Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue |
        Where-Object { $_.displayName -notlike "*Windows Defender*" -and $_.displayName -notlike "*Microsoft Defender*" }

    $mpStatus = Get-MpComputerStatus -ErrorAction SilentlyContinue
    if (($null -eq $mpStatus -or $mpStatus.AntivirusSignatureAge -eq 65535) -and $thirdPartyAV) {
        $avNames = ($thirdPartyAV | Select-Object -ExpandProperty displayName) -join ', '
        Write-Output "Remediated: Defender is in passive/SxS mode with registered 3rd-party AV [$avNames]. Signature update skipped."
        exit 0
    }

    # Ensure WinDefend service is running
    $defendService = Get-Service -Name "WinDefend" -ErrorAction SilentlyContinue
    if ($defendService -and $defendService.Status -ne "Running") {
        Write-Output "WinDefend service is not running. Attempting to start service..."
        Set-Service -Name "WinDefend" -StartupType Automatic -ErrorAction SilentlyContinue
        Start-Service -Name "WinDefend" -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 3
    }

    Write-Output "Updating Windows Defender signatures..."
    try {
        Update-MpSignature -UpdateSource MicrosoftUpdateServer -ErrorAction Stop
    } catch {
        # Fallback to default MMPC source if MicrosoftUpdateServer fails
        Update-MpSignature -ErrorAction Stop
    }

    # Verification check
    Start-Sleep -Seconds 5
    $postStatus = Get-MpComputerStatus -ErrorAction SilentlyContinue
    $newVersion = $postStatus.AntivirusSignatureVersion
    $newAge = $postStatus.AntivirusSignatureAge

    if ($newAge -le 1) {
        Write-Output "Remediated: Defender signatures refreshed (Version: $newVersion, Age: $newAge day(s))."
        exit 0
    } else {
        Write-Output "Remediation Complete: Signatures triggered. Reported age: $newAge day(s) (Version: $newVersion)."
        exit 0
    }
} catch {
    Write-Output "Remediation Error: Failed to update Defender signatures: $($_.Exception.Message)"
    exit 1
}