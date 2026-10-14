<#
.SYNOPSIS
    Configures the print spooler to deny outbound NTLM authentication.
.DESCRIPTION
    Sets 'RpcNamedPipeAuthentication' = 2 (DWORD) under
    'HKLM:\Software\Policies\Microsoft\Windows NT\Printers\RPC'.
    Mitigates PrintNightmare and PetitPotam NTLM relay attacks via the Spooler.
#>

$keyPath = 'HKLM:\Software\Policies\Microsoft\Windows NT\Printers\RPC'
$valName = 'RpcNamedPipeAuthentication'
$valData = 2

try {
    if (-not (Test-Path $keyPath)) {
        New-Item -Path $keyPath -Force | Out-Null
    }

    Set-ItemProperty -Path $keyPath -Name $valName -Value $valData -Type DWord -Force -ErrorAction Stop

    $check = (Get-ItemProperty -Path $keyPath -Name $valName -ErrorAction Stop).$valName
    if ($check -eq 2) {
        Write-Output "Successfully set $valName = 2 (Deny Outbound NTLM) at $keyPath."
        exit 0
    } else {
        Write-Error "Verification failed: $valName is $check (Expected 2)."
        exit 1
    }
} catch {
    Write-Error "Failed configuring Spooler NTLM Deny: $($_.Exception.Message)"
    exit 1
}
