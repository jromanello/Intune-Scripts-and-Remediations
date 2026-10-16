<#
.SYNOPSIS
    Configures PowerShell Remoting over HTTPS (WinRM SSL listener).
.DESCRIPTION
    =============================================================================
    CONFIGURATION REQUIRED BEFORE PRODUCTION DEPLOYMENT:
    - Update $rootCA with your organization's internal Certificate Authority name
      (e.g., "CORP-ISSUING-CA" or "CONTOSO-ROOT-CA").
    - Ensure endpoints have line-of-sight to your PKI/Domain Controller to enroll
      the machine certificate via auto-enrollment (gpupdate).
    =============================================================================
#>

# =============================================================================
# ENVIRONMENT CONFIGURATION - REPLACE WITH YOUR ORGANIZATION'S REAL VALUES
# =============================================================================
$rootCA = "YOUR_INTERNAL_CA_NAME" # <-- Set to your internal CA name (e.g., "CORP-CA")
# =============================================================================

function Set-PoshSSLCert {
    # Set WinRM service to start automatically
    Set-Service WinRM -StartMode Automatic
    Enable-PSRemoting -Force -SkipNetworkProfileCheck

    # Remove any existing conflicting WinRM listeners
    Get-ChildItem WSMan:\localhost\listener | Where-Object {$_.Keys -like "Transport=HTTP*"} | Remove-Item -Recurse -Force

    # Setup the WinRM HTTPS listener with the machine certificate
    New-Item -Path WSMan:\Localhost\Listener -Transport HTTPS -Address * -CertificateThumbprint $certThumbprint -HostName $hostname -Force 
    netsh advfirewall firewall add rule name="Windows Remote Management (HTTPS-In)" dir=in action=allow protocol=TCP localport=5986

    # Add friendly name for identification
    $certinfo.FriendlyName = 'SSL PS Remoting'
}

# Resolve computer hostname
$hostname = ([System.Net.Dns]::GetHostByName(($env:computerName))).Hostname

# Search for machine certificate issued by the internal CA
$certinfo = (Get-ChildItem -Path Cert:\LocalMachine\My | Where-Object {($_.Subject -Like "CN=$hostname*") -and ($_.Issuer -Like "CN=$rootCA*")})
$certThumbprint = $certinfo.Thumbprint
$friendlyName = $certinfo.FriendlyName

# If there is a thumbprint but no friendly name then register the certificate to the listener
if (($certThumbprint) -and (!$friendlyName)) {
    Set-PoShSSLCert
} elseif (!$certThumbprint) {
    # If no certificate is found, trigger Group Policy update to request from CA, then register
    echo n | gpupdate /force
    $certinfo = (Get-ChildItem -Path Cert:\LocalMachine\My | Where-Object {($_.Subject -Like "CN=$hostname*") -and ($_.Issuer -Like "CN=$rootCA*")})
    $certThumbprint = $certinfo.Thumbprint
    if ($certThumbprint) {
        Set-PoShSSLCert
    } else {
        Write-Warning "No machine certificate found from CA '$rootCA'. WinRM HTTPS listener could not be established."
        exit 1
    }
}