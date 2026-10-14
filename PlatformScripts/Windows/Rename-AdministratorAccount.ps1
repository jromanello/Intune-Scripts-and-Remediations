<#
.SYNOPSIS
    Renames the built-in local Administrator account to 'LocAdmin'.
.DESCRIPTION
    Queries the local administrators group and renames the built-in Administrator (RID 500)
    account to 'LocAdmin'. If 'LocAdmin' already exists, it cleans up conflicts first.
#>

[CmdletBinding()]
param(
    [string]$NewName = 'LocAdmin',
    [string]$RemoveOther = 'IT Admin'
)

try {
    # Get local group members
    $administratorsGroup = @(([ADSI]"WinNT://./Administrators").psbase.Invoke('Members') | ForEach-Object {
        $_.GetType().InvokeMember('AdsPath','GetProperty',$null,$($_),$null)
    }) -match '^WinNT'
    
    $administratorsGroup = $administratorsGroup -replace "WinNT://",''

    $newAdmin = $administratorsGroup | Where-Object { $_ -eq "$env:computername/$NewName" }
    $administrator = $administratorsGroup | Where-Object { $_ -eq "$env:computername/Administrator" }

    if ($newAdmin -and $administrator) {
        Write-Host "Both '$NewName' and 'Administrator' exist. Removing duplicate '$NewName'..." -ForegroundColor Yellow
        Remove-LocalUser -Name $NewName -ErrorAction Stop
        Rename-LocalUser -Name "Administrator" -NewName $NewName -ErrorAction Stop
        Write-Output "Renamed 'Administrator' to '$NewName'."
    } elseif ($administrator) {
        Rename-LocalUser -Name "Administrator" -NewName $NewName -ErrorAction Stop
        Write-Output "Renamed 'Administrator' to '$NewName'."
    } else {
        Write-Output "Built-in Administrator account already renamed or not found."
    }

    if ($RemoveOther) {
        $other = $administratorsGroup | Where-Object { $_ -eq "$env:computername/$RemoveOther" }
        if ($other) {
            $accountToRemove = ($other -split '/')[-1]
            Remove-LocalUser -Name $accountToRemove -ErrorAction SilentlyContinue
            Write-Output "Removed legacy account: $accountToRemove"
        }
    }

    exit 0
} catch {
    Write-Error "Failed renaming administrator account: $($_.Exception.Message)"
    exit 1
}
