<#
.SYNOPSIS
    Sets the AutoAcceptSsoPermission registry policy to automatically
    accept SSO permissions on managed devices.
.NOTES
    https://techcommunity.microsoft.com/blog/windows-itpro-blog/now-available-admin-control-for-sso-prompts-in-windows/4534613
#>

$RegPath   = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AAD'
$ValueName = 'AutoAcceptSsoPermission'
$ValueData = 1

try {
    # Create the registry key path if it does not already exist
    if (-not (Test-Path -Path $RegPath)) {
        New-Item -Path $RegPath -Force | Out-Null
    }

    # Create or update the DWORD value
    New-ItemProperty -Path $RegPath -Name $ValueName -Value $ValueData `
        -PropertyType DWord -Force | Out-Null

    Write-Output "Successfully set '$ValueName' = $ValueData at $RegPath"
    exit 0
}
catch {
    Write-Error "Failed to set registry value: $($_.Exception.Message)"
    exit 1
}