<#
.SYNOPSIS
    Renames the built-in local Administrator account and removes legacy admin accounts.
.DESCRIPTION
    =============================================================================
    CONFIGURATION REQUIRED BEFORE PRODUCTION DEPLOYMENT:
    - Set $NewName to your organization's standardized local admin account name
      (e.g., 'LocalAdmin', 'CorpAdmin', etc.).
    - Set $RemoveOther to any legacy administrator username that should be cleaned
      up across the fleet, or set to $null if not applicable.
    =============================================================================
#>

[CmdletBinding()]
param(
    # =========================================================================
    # PARAMETER CONFIGURATION - REPLACE WITH YOUR ORGANIZATION'S REAL VALUES
    # =========================================================================
    [string]$NewName = 'YOUR_LOCAL_ADMIN_NAME',       # <-- e.g., 'LocAdmin'
    [string]$RemoveOther = 'LEGACY_ADMIN_TO_REMOVE'   # <-- e.g., 'OldAdmin' or $null
    # =========================================================================
)

try {
    # Get local group members via ADSI
    $administratorsGroup = @(([ADSI]"WinNT://./Administrators").psbase.Invoke('Members') | ForEach-Object {
        $_.GetType().InvokeMember('AdsPath','GetProperty',$null,$($_),$null)
    }) -match '^WinNT'
    
    $administratorsGroup = $administratorsGroup -replace "WinNT://",''

    $newAdmin = $administratorsGroup | Where-Object { $_ -eq "$env:computername/$NewName" }
    $administrator = $administratorsGroup | Where-Object { $_ -eq "$env:computername/Administrator" }

    if ($newAdmin -and $administrator) {
        Write-Host "Both '$NewName' and 'Administrator' exist. Removing duplicate '$NewName'..." -ForegroundColor Yellow
        Remove-LocalUser -Name $NewName -ErrorAction Stop
        Rename-LocalUser -Name "Administrator" -NewName $NewName -ErrorAction Stop
        Write-Output "Renamed 'Administrator' to '$NewName'."
    } elseif ($administrator) {
        Rename-LocalUser -Name "Administrator" -NewName $NewName -ErrorAction Stop
        Write-Output "Renamed 'Administrator' to '$NewName'."
    } else {
        Write-Output "Built-in Administrator account already renamed or not found."
    }

    if ($RemoveOther -and ($RemoveOther -ne 'LEGACY_ADMIN_TO_REMOVE')) {
        $other = $administratorsGroup | Where-Object { $_ -eq "$env:computername/$RemoveOther" }
        if ($other) {
            $accountToRemove = ($other -split '/')[-1]
            Remove-LocalUser -Name $accountToRemove -ErrorAction SilentlyContinue
            Write-Output "Removed legacy account: $accountToRemove"
        }
    }

    exit 0
} catch {
    Write-Error "Failed renaming administrator account: $($_.Exception.Message)"
    exit 1
}
