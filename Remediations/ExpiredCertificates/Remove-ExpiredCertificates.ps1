<#
.SYNOPSIS
    Removes expired certificates from the LocalMachine Personal (My) store.
.DESCRIPTION
    Deletes expired certificates from 'Cert:\LocalMachine\My'.
    Safeguards:
    - Strictly scoped to LocalMachine\My (does not touch Root or CA stores).
    - Excludes Microsoft Intune / MDM certificates.
    
    Exit 0 = Successfully removed expired certificates (or none to remove).
    Exit 1 = Failure during removal.
#>

$store = "Cert:\LocalMachine\My"
$now = Get-Date

if (-not (Test-Path $store)) {
    Write-Output "Remediation: Store $store not present."
    exit 0
}

$removed = [System.Collections.Generic.List[string]]::new()
$errors = [System.Collections.Generic.List[string]]::new()

$certs = Get-ChildItem -Path $store -ErrorAction SilentlyContinue

foreach ($cert in $certs) {
    # Skip Intune / Microsoft MDM device identity certificates
    if ($cert.Issuer -like "*Intune*" -or $cert.Issuer -like "*Microsoft Device Management*") {
        continue
    }

    if ($cert.NotAfter -lt $now) {
        $thumb = $cert.Thumbprint
        $subj = $cert.Subject
        try {
            $certPath = Join-Path -Path $cert.PSParentPath -ChildPath $thumb
            Remove-Item -Path $certPath -Force -ErrorAction Stop
            $removed.Add("$thumb ($subj)")
        } catch {
            $errors.Add("Failed removing $thumb : $($_.Exception.Message)")
        }
    }
}

if ($errors.Count -gt 0) {
    Write-Output "Remediation Errors: $($errors -join '; ')"
    exit 1
} elseif ($removed.Count -gt 0) {
    Write-Output "Remediated: Removed $($removed.Count) expired certificate(s): $($removed -join '; ')"
    exit 0
} else {
    Write-Output "Remediated: No expired certificates required removal."
    exit 0
}