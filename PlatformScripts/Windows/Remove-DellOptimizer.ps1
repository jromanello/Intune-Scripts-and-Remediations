<#
.SYNOPSIS
    Uninstalls Dell Optimizer service and AppX package from Dell laptops.
.DESCRIPTION
    Checks both 64-bit and WOW6432Node uninstall registries for Dell Optimizer Service,
    executes silent uninstallation, and removes the Dell Optimizer AppX package.
#>

$removedAnything = $false

# 1. Uninstall Dell Optimizer MSI / Service
$uninstallKeys = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

foreach ($key in $uninstallKeys) {
    $apps = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match "Dell Optimizer" }
    foreach ($app in $apps) {
        if ($app.UninstallString) {
            Write-Host "Found $($app.DisplayName). Executing uninstaller..." -ForegroundColor Cyan
            try {
                $uninst = $app.UninstallString
                Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$uninst`" -silent" -Wait -NoNewWindow
                $removedAnything = $true
            } catch {
                Write-Warning "Failed running uninstaller for $($app.DisplayName): $($_.Exception.Message)"
            }
        }
    }
}

# 2. Remove Dell Optimizer AppX package
$appx = Get-AppxPackage -AllUsers -Name "*DellOptimizer*" -ErrorAction SilentlyContinue
foreach ($pkg in $appx) {
    Write-Host "Removing AppX: $($pkg.PackageFullName)..." -ForegroundColor Cyan
    Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction SilentlyContinue
    $removedAnything = $true
}

if ($removedAnything) {
    Write-Output "Dell Optimizer cleanup executed successfully."
} else {
    Write-Output "Dell Optimizer not detected on this system."
}

exit 0
