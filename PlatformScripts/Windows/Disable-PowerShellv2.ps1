<#
.SYNOPSIS
    Disables the legacy Windows PowerShell 2.0 optional feature.
.DESCRIPTION
    PowerShell v2 is deprecated, lacks AMSI (Antimalware Scan Interface) support,
    and lacks script block logging. Disabling it blocks downgrade attacks.
#>

$featureName = "MicrosoftWindowsPowerShellV2"

try {
    $feature = Get-WindowsOptionalFeature -Online -FeatureName $featureName -ErrorAction SilentlyContinue

    if ($null -eq $feature) {
        Write-Output "PowerShell v2 feature is not present on this Windows build."
        exit 0
    }

    if ($feature.State -eq 'Disabled') {
        Write-Output "PowerShell v2 is already disabled."
        exit 0
    }

    Disable-WindowsOptionalFeature -Online -FeatureName $featureName -NoRestart -ErrorAction Stop | Out-Null
    Write-Output "Successfully disabled PowerShell v2 ($featureName)."
    exit 0
} catch {
    Write-Error "Failed to disable PowerShell v2: $($_.Exception.Message)"
    exit 1
}
