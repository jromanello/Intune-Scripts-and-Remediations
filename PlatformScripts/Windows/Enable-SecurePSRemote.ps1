function Set-PoshSSLCert {
    # Set WinRM
    Set-Service WinRM -StartMode Automatic
    Enable-PSRemoting

    # Remove any existing WinRM listeners
    Get-ChildItem WSMan:\localhost\listener | Where-Object {$_.Keys -like "Transport=HTTP*"} | Remove-Item -Recurse -Force

    # Setup the WinRM HTTPS listener with the cert
    New-Item -Path WSMan:\Localhost\Listener -Transport HTTPS -Address * -CertificateThumbprint $certThumbprint -HostName $hostname -Force 
    netsh advfirewall firewall add rule name="Windows Remote Management (HTTPS-In)" dir=in action=allow protocol=TCP localport=5986

    # Add friendly name
    $certinfo.FriendlyName = 'SSL PS Remoting'
}

# Params
$rootCA = "Scotland-CA"

# Vars
$hostname = ([System.Net.Dns]::GetHostByName(($env:computerName))).Hostname
$certinfo = (Get-ChildItem -Path Cert:\LocalMachine\My | Where-Object {($_.Subject -Like "CN=$hostname*") -and ($_.Issuer -Like "CN=$RootCA*")})
$certThumbprint = $certinfo.Thumbprint
$friendlyName = $certinfo.FriendlyName

# If there is a thumbprint but no friendly name then register the certificate to the listener
if (($certThumbprint) -and (!$friendlyName)) {
    Set-PoShSSLCert
} elseif (!$certThumbprint) {
    # If there is no thumbprint then pull the cert down then register it
    echo n | gpupdate /force
    Set-PoShSSLCert
}