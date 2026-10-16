<#
.SYNOPSIS
    Detects if Windows has a pending reboot flag set (Reporting Only).
.DESCRIPTION
    Checks standard Component Based Servicing (CBS), Windows Update,
    Session Manager (PendingFileRenameOperations), and Intune Management Extension registry locations.
    Emits the specific pending reasons to STDOUT for Intune Proactive Remediation reporting.
    
    Architecture Note: Operates as a Detection-Only script. Automated remediation is intentionally
    omitted to prevent forced user disruptions, relying on native Windows Autopatch / Windows Update
    Active Hours and restart notification deadlines to handle restarts gracefully.
    
    Exit 0 = Compliant (No reboot pending)
    Exit 1 = Non-Compliant / Action Required (Reboot pending)
#>

$rebootReasons = [System.Collections.Generic.List[string]]::new()

# 1. Component Based Servicing (CBS)
$cbsKeys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootInProgress',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\PackagesPending'
)
foreach ($key in $cbsKeys) {
    if (Test-Path $key) {
        $rebootReasons.Add("CBS ($($key.Split('\')[-1]))")
    }
}

# 2. Windows Update
$wuKeys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\PostRebootReporting'
)
foreach ($key in $wuKeys) {
    if (Test-Path $key) {
        $rebootReasons.Add("WindowsUpdate ($($key.Split('\')[-1]))")
    }
}

# 3. Pending File Rename Operations
$sessionManagerKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
try {
    $sessionProps = Get-ItemProperty -Path $sessionManagerKey -ErrorAction SilentlyContinue
    if ($sessionProps.PendingFileRenameOperations) {
        $rebootReasons.Add("PendingFileRenameOperations")
    }
    if ($sessionProps.PendingFileRenameOperations2) {
        $rebootReasons.Add("PendingFileRenameOperations2")
    }
} catch {}

# 4. Intune Management Extension (IME) Reboot Flag
$imeKey = 'HKLM:\SOFTWARE\Microsoft\IntuneManagementExtension\RebootSettings\RebootFlag'
if (Test-Path $imeKey) {
    $rebootReasons.Add("IntuneManagementExtension")
}

# 5. Computer Name change pending
try {
    $activeName = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName' -ErrorAction SilentlyContinue).ComputerName
    $pendingName = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName' -ErrorAction SilentlyContinue).ComputerName
    if ($activeName -and $pendingName -and ($activeName -ne $pendingName)) {
        $rebootReasons.Add("ComputerNameChangePending ($activeName -> $pendingName)")
    }
} catch {}

# -------------------------------------------------------------
# Evaluation & Intune Output
# -------------------------------------------------------------
if ($rebootReasons.Count -gt 0) {
    $reasonSummary = $rebootReasons -join '; '
    Write-Output "NonCompliant: Pending reboot required [$reasonSummary]"
    exit 1
} else {
    Write-Output "Compliant: No pending reboot detected."
    exit 0
}