<#
.SYNOPSIS
    Remediates local administrative shares by enabling AutoShareWks (Value = 1).
.DESCRIPTION
    Sets 'AutoShareWks' = 1 (DWORD) under 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters'
    and refreshes the Server service (LanmanServer) safely.
    
    Exit 0 = Successfully enabled.
    Exit 1 = Failed to configure.
#>

$regPath = "HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters"

try {
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    Set-ItemProperty -Path $regPath -Name "AutoShareWks" -Value 1 -Type DWord -Force -ErrorAction Stop

    # Refresh LanmanServer service safely
    $service = Get-Service -Name LanmanServer -ErrorAction SilentlyContinue
    if ($service) {
        if ($service.Status -eq 'Running') {
            Restart-Service -Name LanmanServer -Force -ErrorAction Stop
        } else {
            Start-Service -Name LanmanServer -ErrorAction Stop
        }
    }

    Write-Output "Remediated: AutoShareWks set to 1 (DWORD) and LanmanServer service refreshed."
    exit 0
} catch {
    Write-Output "Remediation Error: $($_.Exception.Message)"
    exit 1
}