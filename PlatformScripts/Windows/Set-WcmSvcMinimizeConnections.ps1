<#
.SYNOPSIS
    Intune Platform Script: Disable fMinimizeConnections (WcmSvc)
.DESCRIPTION
    Sets fMinimizeConnections = 0 (REG_DWORD) under
    HKLM:\SOFTWARE\Policies\Microsoft\Windows\WcmSvc\Local.
    Creates missing registry keys if they do not exist.
.NOTES
    Intune Settings:
      - Run this script using the logged on credentials: No (SYSTEM)
      - Enforce script signature check: No
      - Run script in 64 bit PowerShell Host: Yes
    Exit Codes:
      - 0 = Success / Compliant
      - 1 = Failure / Non-Compliant
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$RegistryPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WcmSvc\Local'
$ValueName    = 'fMinimizeConnections'
$TargetValue  = 0

try {
    # Ensure the target registry key path exists (creates intermediate keys if missing)
    if (-not (Test-Path -LiteralPath $RegistryPath)) {
        Write-Output "Registry path not found. Creating: $RegistryPath"
        $null = New-Item -Path $RegistryPath -Force
    }

    # Check current value if it exists
    $existingProperty = Get-ItemProperty -LiteralPath $RegistryPath -Name $ValueName -ErrorAction SilentlyContinue
    if ($null -ne $existingProperty -and $existingProperty.$ValueName -eq $TargetValue) {
        Write-Output "COMPLIANT: '$ValueName' at '$RegistryPath' is already set to $TargetValue (REG_DWORD)."
        exit 0
    }

    # Create or update the DWORD value
    $null = New-ItemProperty -LiteralPath $RegistryPath -Name $ValueName -Value $TargetValue -PropertyType DWord -Force

    # Verify the change
    $verifyProperty = Get-ItemProperty -LiteralPath $RegistryPath -Name $ValueName -ErrorAction Stop
    if ($verifyProperty.$ValueName -eq $TargetValue) {
        Write-Output "SUCCESS: Set '$ValueName' to $TargetValue (REG_DWORD) at '$RegistryPath'."
        exit 0
    }
    else {
        Write-Output "FAILURE: Verification failed for '$ValueName' at '$RegistryPath'. Current value: $($verifyProperty.$ValueName)"
        exit 1
    }
}
catch {
    Write-Output "ERROR: Failed to configure '$ValueName' at '$RegistryPath'. Details: $($_.Exception.Message)"
    exit 1
}
