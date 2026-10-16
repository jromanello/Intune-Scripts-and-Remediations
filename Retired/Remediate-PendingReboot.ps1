<#
.SYNOPSIS
    [RETIRED / REFERENCE ONLY] Remediates pending reboot state by safely scheduling an overnight reboot.
.DESCRIPTION
    =============================================================================
    CONFIGURATION REQUIRED BEFORE PRODUCTION DEPLOYMENT:
    - Update $shutdownComment with your organization's IT broadcast message.
    - NOTE: Automated reboot scripts are retired in favor of native Windows Autopatch
      and Windows Update for Business Active Hours. Retained for architectural reference.
    =============================================================================
#>

$currentHour = (Get-Date).Hour
$taskName = "Intune-Overnight-Reboot"
$countdownSeconds = 300 # 5 minutes warning

# =============================================================================
# NOTIFICATION CONFIGURATION - REPLACE WITH YOUR ORGANIZATION'S REAL VALUES
# =============================================================================
$shutdownComment = "IT Department: Scheduled restart in 5 minutes to complete critical system updates. Please save your work."
# =============================================================================

function Show-UserNotificationAndReboot {
    param([int]$Seconds, [string]$Comment)

    # Trigger shutdown with 5-minute countdown and system broadcast message
    & shutdown.exe /r /t $Seconds /c $Comment /d p:2:4
}

# 1. Overnight Window Check (Between Midnight and 5:00 AM)
if ($currentHour -ge 0 -and $currentHour -lt 5) {
    Write-Output "Remediation: Overnight maintenance window active (Hour: $currentHour). Initiating reboot with 5-minute countdown..."
    Show-UserNotificationAndReboot -Seconds $countdownSeconds -Comment $shutdownComment
    exit 0
}

# 2. Daytime / Business Hours: Schedule Overnight Restart for 02:00 AM
try {
    # Calculate next 2:00 AM timestamp
    $targetTime = (Get-Date).Date.AddDays(1).AddHours(2)
    $targetTimeString = $targetTime.ToString("HH:mm")
    $targetDateString = $targetTime.ToString("MM/dd/yyyy")

    # Target execution parameters
    $actionArgs = "/r /t $countdownSeconds /c `"$shutdownComment`" /d p:2:4"

    # Strategy A: Use native PowerShell ScheduledTasks cmdlets (avoids CLI quote-parsing bugs)
    $registered = $false
    try {
        $action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\shutdown.exe" -Argument $actionArgs
        $trigger = New-ScheduledTaskTrigger -Once -At $targetTime
        $principal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        $registered = $true
    } catch {
        # Strategy B Fallback: Use schtasks.exe with explicit quote escaping around the entire /tr command line
        $escapedTr = "\`"$env:SystemRoot\System32\shutdown.exe\`" /r /t $countdownSeconds /c \`"$shutdownComment\`" /d p:2:4"
        $schtasksCmd = "schtasks.exe /create /tn `"$taskName`" /tr `"$escapedTr`" /sc once /st $targetTimeString /sd $targetDateString /ru `"SYSTEM`" /rl HIGHEST /f"
        $null = cmd.exe /c $schtasksCmd
        if ($LASTEXITCODE -eq 0) {
            $registered = $true
        } else {
            throw "Failed to schedule task via Register-ScheduledTask ($($_.Exception.Message)) and schtasks.exe (ExitCode: $LASTEXITCODE)."
        }
    }

    if ($registered) {
        Write-Output "Remediation: Registered overnight scheduled task '$taskName' for $targetDateString at $targetTimeString with 5-minute countdown."
        exit 0
    } else {
        Write-Output "Remediation Failed: Unable to register scheduled task."
        exit 1
    }
} catch {
    Write-Output "Remediation Error: $($_.Exception.Message)"
    exit 1
}