# Intune Scripts and Remediations

A curated collection of production-tested Microsoft Intune PowerShell scripts, including Platform Scripts and Proactive Remediations (Detect & Remediate).

## Configuration & Placeholders

Scripts that rely on organization-specific parameters (such as internal PKI Certificate Authority names or custom local administrator account names) include a clear configuration banner near the top of the script.

> **Note**: Before deploying to production, review the top of each script and replace placeholders (e.g., `YOUR_INTERNAL_CA_NAME`, `YOUR_LOCAL_ADMIN_NAME`) with your organization's actual values.

## Structure

```
├── PlatformScripts/
│   └── Windows/
│       ├── Disable-PowerShellv2.ps1
│       ├── Enable-SecurePSRemote.ps1
│       ├── Remove-DellOptimizer.ps1
│       ├── Remove-ManageEngineSelfServiceLink.ps1
│       ├── Remove-XboxGamingOverlay.ps1
│       ├── Rename-AdministratorAccount.ps1
│       ├── Set-AutoAcceptSsoPermission.ps1
│       ├── Set-RpcNamedPipeAuthentication.ps1
│       └── Set-WebView2AuthFlow.ps1
├── Remediations/
│   ├── CVE-2013-3900/
│   ├── DefenderUpdate/
│   ├── ExpiredCertificates/
│   ├── LocalAdminShares/
│   └── PendingReboot/
└── Retired/
    └── Remediate-PendingReboot.ps1
```

## License

This repository is licensed under the [MIT License](LICENSE).
