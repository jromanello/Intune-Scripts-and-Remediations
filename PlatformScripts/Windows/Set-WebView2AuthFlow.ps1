<#
.SYNOPSIS
    Enables modern Microsoft Entra ID authentication flows using WebView2.
.DESCRIPTION
    Sets 'WebView2Integration' = 1 (DWORD) under 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AAD'.
    Modernizes desktop sign-in prompts to support FIDO2/Passkeys, WebAuthn, and Conditional Access.
    Reference: KB4476166
#>

$regPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AAD"
$valueName = "WebView2Integration"
$valueData = 1

try {
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    Set-ItemProperty -Path $regPath -Name $valueName -Value $valueData -Type DWord -Force -ErrorAction Stop

    $verified = (Get-ItemPropertyValue -Path $regPath -Name $valueName -ErrorAction SilentlyContinue)
    if ($verified -eq 1) {
        Write-Output "Successfully enabled WebView2Integration (Value = 1) under $regPath."
        exit 0
    } else {
        Write-Error "Verification failed: $valueName is '$verified' (Expected: 1)."
        exit 1
    }
} catch {
    Write-Error "Failed to configure WebView2 auth flow: $($_.Exception.Message)"
    exit 1
}
