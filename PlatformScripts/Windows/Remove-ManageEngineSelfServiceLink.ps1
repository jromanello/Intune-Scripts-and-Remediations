<#
.SYNOPSIS
    Removes the ManageEngine Endpoint Central Self Service Portal desktop and start menu shortcuts.
.DESCRIPTION
    =============================================================================
    CONFIGURATION NOTE:
    - This script removes legacy Endpoint Central Self Service shortcuts from public
      desktops and the Start Menu when migrating to a new primary IT service portal.
    =============================================================================
#>

$shortcuts = @(
    "C:\Users\Public\Desktop\*Self Service*.lnk",
    "C:\Users\Public\Desktop\*Desktop Central*.lnk",
    "C:\Users\Public\Desktop\*ManageEngine*.lnk",
    "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\*ManageEngine*Self Service*.lnk"
)

$removedCount = 0

foreach ($pattern in $shortcuts) {
    $files = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue
    foreach ($file in $files) {
        try {
            Remove-Item -Path $file.FullName -Force -ErrorAction Stop
            Write-Output "Removed shortcut: $($file.FullName)"
            $removedCount++
        } catch {
            Write-Warning "Failed to remove $($file.FullName): $($_.Exception.Message)"
        }
    }
}

if ($removedCount -eq 0) {
    Write-Output "No ManageEngine Self Service shortcuts found on system."
} else {
    Write-Output "Successfully cleaned up $removedCount ManageEngine shortcut(s)."
}

exit 0
