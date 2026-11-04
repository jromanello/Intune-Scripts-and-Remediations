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
      - Exit Code 0: Compliant (already restricted, successfully applied, or no WLAN hardware/service present)
      - Exit Code 1: Non-Compliant / Execution failure
#>

$ErrorActionPreference = 'Stop'

function Test-ProfileCreationRestricted {
    # 1. Check if the Wireless AutoConfig service exists and is running
    $wlanService = Get-Service -Name 'WlanSvc' -ErrorAction SilentlyContinue
    if (-not $wlanService -or $wlanService.Status -ne 'Running') {
        Write-Output "Wireless AutoConfig Service (WlanSvc) is not running. WLAN profile creation not applicable (Compliant)."
        return $true
    }

    # 2. Query createalluserprofile setting directly
    $output = & netsh.exe wlan show createalluserprofile 2>&1
    $exitCode = $LASTEXITCODE
    $outputText = $output -join ' '

    # If no wireless interface exists or service is inactive, treat as compliant / not applicable
    if ($outputText -match 'not running|no wireless interface|not supported') {
        Write-Output "No active wireless interface or service present. WLAN restriction not applicable (Compliant)."
        return $true
    }

    if ($exitCode -ne 0) {
        throw "Unable to query WLAN profile restriction via netsh. Exit code: $exitCode. Output: $outputText"
    }

    Write-Output "Current Setting: $outputText"

    # Restricted state: 'not allowed' or 'only group policy'
    return ($outputText -match 'not allowed|disabled|only')
}

try {
    # 1. Hardware Guardrail: Check for physical Wi-Fi network adapters
    $wifiAdapters = @(
        Get-NetAdapter -ErrorAction SilentlyContinue |
            Where-Object { 
                $_.PhysicalMediaType -match '802\.11' -or 
                $_.MediaType -match '802\.11' -or 
                $_.InterfaceDescription -match 'Wi-Fi|Wireless|802\.11|WLAN'
            }
    )

    if ($wifiAdapters.Count -eq 0) {
        Write-Output "No physical Wi-Fi adapters detected on this device. WLAN restriction not applicable (Compliant)."
        exit 0
    }
    else {
        Write-Output "Detected $($wifiAdapters.Count) Wi-Fi adapter(s): $(($wifiAdapters.Name) -join ', ')."

        # 2. Check whether restriction is already active
        if (Test-ProfileCreationRestricted) {
            Write-Output "Already compliant. All-user Wi-Fi profile creation is restricted."
            exit 0
        }

        # 3. Apply restriction
        Write-Output "Applying restriction: netsh.exe wlan set createalluserprofile enabled=no"
        $setResult = & netsh.exe wlan set createalluserprofile enabled=no 2>&1
        $setExitCode = $LASTEXITCODE

        if ($setResult) {
            Write-Output ($setResult -join [Environment]::NewLine)
        }

        if ($setExitCode -ne 0) {
            throw "Failed to apply restriction via netsh. Exit code: $setExitCode"
        }

        # 4. Verify post-application
        if (-not (Test-ProfileCreationRestricted)) {
            throw "Verification failed: all-user profile creation is still permitted."
        }

        Write-Output "Successfully applied and verified all-user Wi-Fi profile restriction."
        exit 0
    }
}
catch {
    Write-Output "Script execution failed: $($_.Exception.Message)"
    exit 1
}
