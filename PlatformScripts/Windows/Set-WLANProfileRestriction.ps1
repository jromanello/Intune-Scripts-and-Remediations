<#
.SYNOPSIS
    Restricts all-user Wi-Fi (WLAN) profile creation on managed Windows endpoints.
.DESCRIPTION
    Applies the CIS Benchmark / Zero Trust recommendation:
    netsh.exe wlan set createalluserprofile enabled=no
    
    This ensures standard users cannot create global wireless profiles that apply
    system-wide or connect prior to user logon, mitigating rogue network persistence.
    Enterprise-managed Wi-Fi profiles pushed via Intune MDM are unaffected.

    Intune Execution Model:
      - Context: Runs as SYSTEM (Elevated)
      - Exit Code 0: Compliant (already restricted, successfully applied, or no WLAN hardware present)
      - Exit Code 1: Non-Compliant / Execution failure
#>

$ErrorActionPreference = 'Stop'

function Test-ProfileCreationRestricted {
    $WlanSettings = & netsh.exe wlan show settings 2>&1
    $CommandExitCode = $LASTEXITCODE

    if ($CommandExitCode -ne 0) {
        throw "Unable to read WLAN settings via netsh. Exit code: $CommandExitCode"
    }

    $ProfileCreationSetting = @(
        $WlanSettings |
            Where-Object { $_ -match 'all user profile' }
    )

    if ($ProfileCreationSetting.Count -eq 0) {
        throw 'Unable to locate the all-user profile creation setting in netsh output.'
    }

    $SettingText = $ProfileCreationSetting -join ' '
    Write-Output "Current Setting: $SettingText"

    # Restricted state is represented by 'only' (group policy only) or 'not allowed' / 'disabled'
    return ($SettingText -match 'not allowed|disabled|only')
}

try {
    # 1. Hardware Guardrail: If no physical Wi-Fi adapter exists on the endpoint, exit cleanly
    $wifiAdapter = Get-NetAdapter -ErrorAction SilentlyContinue |
        Where-Object { $_.PhysicalMediaType -eq 'Native 802.11' -or $_.MediaType -eq 'Native 802.11' -or $_.InterfaceDescription -match 'Wi-Fi|Wireless|802\.11' }

    if (-not $wifiAdapter) {
        Write-Output "No physical Wi-Fi adapters detected on this device. WLAN restriction not applicable."
        exit 0
    }

    # 2. Check whether restriction is already active
    if (Test-ProfileCreationRestricted) {
        Write-Output "Already compliant. All-user Wi-Fi profile creation is restricted."
        exit 0
    }

    # 3. Apply restriction
    Write-Output "Applying restriction: netsh.exe wlan set createalluserprofile enabled=no"
    $CommandOutput = & netsh.exe wlan set createalluserprofile enabled=no 2>&1
    $CommandExitCode = $LASTEXITCODE

    if ($CommandOutput) {
        Write-Output ($CommandOutput -join [Environment]::NewLine)
    }

    if ($CommandExitCode -ne 0) {
        throw "Failed to apply restriction via netsh. Exit code: $CommandExitCode"
    }

    # 4. Verify post-application
    if (-not (Test-ProfileCreationRestricted)) {
        throw "Verification failed: all-user profile creation still reported as enabled."
    }

    Write-Output "Successfully applied and verified all-user Wi-Fi profile restriction."
    exit 0
}
catch {
    Write-Error "Script execution failed: $($_.Exception.Message)"
    exit 1
}
