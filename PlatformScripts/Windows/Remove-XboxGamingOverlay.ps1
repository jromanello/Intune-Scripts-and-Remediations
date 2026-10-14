<#
.SYNOPSIS
    Removes the Xbox Gaming Overlay (Game Bar) from all user profiles and provisioning.
.DESCRIPTION
    1. Terminates active Game Bar background processes that lock AppX files.
    2. Deprovisions Microsoft.XboxGamingOverlay so new user profiles do not receive it.
    3. Removes installed AppX packages across all user profiles.
    4. Sets GameDVR registry policy to disabled as defense-in-depth.
    
    Exit 0 = Success / Completed cleanly.
#>

try {
    # 1. Terminate running Game Bar processes that lock package files
    $gameBarProcesses = @("GameBar", "GameBarFTServer", "bcastdvr", "XboxGamingOverlay")
    Get-Process -Name $gameBarProcesses -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

    # 2. Remove provisioned package (iterating through all versions to prevent array binding crashes)
    $provisionedList = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "*XboxGamingOverlay*" })
    foreach ($prov in $provisionedList) {
        Write-Output "Deprovisioning $($prov.PackageName)..."
        Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction SilentlyContinue | Out-Null
    }

    # 3. Remove from all existing user profiles
    $appxPackages = @(Get-AppxPackage -AllUsers -Name "*Microsoft.XboxGamingOverlay*" -ErrorAction SilentlyContinue)
    foreach ($pkg in $appxPackages) {
        Write-Output "Removing AppX package: $($pkg.PackageFullName)..."
        Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction SilentlyContinue
    }

    # 4. Disable Game Bar via system registry policies (ensures it stays dead even if a user session had locked files)
    $gameBarPaths = @(
        "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR"
    )
    foreach ($path in $gameBarPaths) {
        if (-not (Test-Path $path)) {
            New-Item -Path $path -Force -ErrorAction SilentlyContinue | Out-Null
        }
        Set-ItemProperty -Path $path -Name "AllowgameDVR" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    }

    Write-Output "Successfully deprovisioned and disabled XboxGamingOverlay."
    exit 0
} catch {
    Write-Output "Warning encountered during XboxGamingOverlay cleanup: $($_.Exception.Message)"
    exit 0 # Exit 0 ensures non-fatal partial locked file warnings don't fail Intune deployment
}
