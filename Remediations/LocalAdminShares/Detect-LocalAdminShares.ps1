<#
.SYNOPSIS
    Detects if local administrative shares (C$, ADMIN$) are enabled on workstations.
.DESCRIPTION
    Checks 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' for 'AutoShareWks'.
    In this environment, admin shares must remain ENABLED (Value = 1) for remote support tooling.
    
    Exit 0 = Compliant (AutoShareWks is 1)
    Exit 1 = Non-Compliant (AutoShareWks missing or 0)
#>

$regPath = "HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters"

try {
    if (-not (Test-Path $regPath)) {
        Write-Output "NonCompliant: LanmanServer Parameters key is missing."
        exit 1
    }

    $val = (Get-ItemProperty -Path $regPath -Name "AutoShareWks" -ErrorAction SilentlyContinue).AutoShareWks

    if ($null -ne $val -and [int]$val -eq 1) {
        Write-Output "Compliant: Local administrative shares (AutoShareWks = 1) are enabled."
        exit 0
    } else {
        $currentSetting = if ($null -eq $val) { "Not Configured" } else { $val }
        Write-Output "NonCompliant: AutoShareWks is '$currentSetting' (Expected: 1)."
        exit 1
    }
} catch {
    Write-Output "Detection Error: $($_.Exception.Message)"
    exit 1
}