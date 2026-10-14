<#
.SYNOPSIS
    Detects expired certificates in the LocalMachine Personal (My) store.
.DESCRIPTION
    Specifically checks 'Cert:\LocalMachine\My' for certificates whose 'NotAfter' date has passed.
    Safeguards:
    - Explicitly excludes active Microsoft Intune MDM device certificates to prevent enrollment loss.
    - Excludes Root and Intermediate CA stores to prevent breaking legacy code-signing trust.
    
    Exit 0 = Compliant (No expired certificates found)
    Exit 1 = Non-Compliant (Expired certificates detected)
#>

$store = "Cert:\LocalMachine\My"
$now = Get-Date

if (-not (Test-Path $store)) {
    Write-Output "Compliant: Certificate store $store does not exist."
    exit 0
}

$expiredCerts = [System.Collections.Generic.List[PSCustomObject]]::new()

$certs = Get-ChildItem -Path $store -ErrorAction SilentlyContinue

foreach ($cert in $certs) {
    # Skip Intune / Microsoft MDM device identity certificates
    if ($cert.Issuer -like "*Intune*" -or $cert.Issuer -like "*Microsoft Device Management*") {
        continue
    }

    if ($cert.NotAfter -lt $now) {
        $expiredCerts.Add([PSCustomObject]@{
            Thumbprint = $cert.Thumbprint
            Subject    = $cert.Subject
            NotAfter   = $cert.NotAfter.ToString("yyyy-MM-dd")
        })
    }
}

if ($expiredCerts.Count -gt 0) {
    $summary = ($expiredCerts | ForEach-Object { "$($_.Thumbprint) ($($_.Subject)) [Expired: $($_.NotAfter)]" }) -join '; '
    Write-Output "NonCompliant: $($expiredCerts.Count) expired certificate(s) in LocalMachine\My: $summary"
    exit 1
} else {
    Write-Output "Compliant: No expired certificates in LocalMachine\My."
    exit 0
}