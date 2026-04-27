#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Reference script for the most common Active Directory help desk operations.
    Run individual sections as needed — these are not meant to be run top to bottom.
#>

Set-StrictMode -Version Latest

# ── Password Reset ────────────────────────────────────────────────────────────
# Always force a password change on next login so the user sets their own password.
# Never tell the user what the temporary password is — they should set it themselves.

function Reset-UserPassword {
    param(
        [Parameter(Mandatory)] [string] $Username,
        [Parameter(Mandatory)] [string] $TempPassword
    )
    $secure = ConvertTo-SecureString $TempPassword -AsPlainText -Force
    Set-ADAccountPassword -Identity $Username -Reset -NewPassword $secure
    Set-ADUser            -Identity $Username -ChangePasswordAtLogon $true
    Write-Host "Password reset for $Username. User must change it on next login." -ForegroundColor Green
}

# Example:
# Reset-UserPassword -Username 'bob.patel' -TempPassword 'NewPass@2026!'


# ── Unlock Locked Account ─────────────────────────────────────────────────────
# Accounts lock after repeated failed login attempts (configured in Password Policy GPO).

function Unlock-LockedUser {
    param([Parameter(Mandatory)] [string] $Username)
    Unlock-ADAccount -Identity $Username
    Write-Host "Account unlocked: $Username" -ForegroundColor Green
}

# Example:
# Unlock-LockedUser -Username 'carol.jones'


# ── Check Lock Status ─────────────────────────────────────────────────────────

function Get-LockStatus {
    param([Parameter(Mandatory)] [string] $Username)
    Get-ADUser -Identity $Username -Properties LockedOut, BadLogonCount, LastBadPasswordAttempt |
        Select-Object Name, LockedOut, BadLogonCount, LastBadPasswordAttempt
}

# Example:
# Get-LockStatus -Username 'carol.jones'


# ── Offboard (Disable) Account ────────────────────────────────────────────────
# Disable rather than delete. Disabling preserves group memberships and audit history.
# Deletion is permanent and removes the security identifier (SID) — cannot be recovered.

function Disable-DepartingUser {
    param([Parameter(Mandatory)] [string] $Username)
    Disable-ADAccount -Identity $Username
    Write-Host "Account disabled: $Username" -ForegroundColor Yellow
    Write-Host "Group memberships and account history are preserved." -ForegroundColor Gray
}

# Example:
# Disable-DepartingUser -Username 'david.smith'


# ── Find All Disabled Accounts ────────────────────────────────────────────────

function Get-DisabledAccounts {
    Search-ADAccount -AccountDisabled |
        Select-Object Name, SamAccountName, DistinguishedName |
        Sort-Object Name
}

# Get-DisabledAccounts


# ── Check Group Membership ────────────────────────────────────────────────────

function Get-UserGroups {
    param([Parameter(Mandatory)] [string] $Username)
    Get-ADPrincipalGroupMembership -Identity $Username |
        Select-Object Name, GroupCategory, GroupScope |
        Sort-Object Name
}

# Example:
# Get-UserGroups -Username 'alice.chen'


# ── Move User to a Different OU ───────────────────────────────────────────────
# Used during internal transfers (e.g., employee moves from Sales to Finance).

function Move-UserToOU {
    param(
        [Parameter(Mandatory)] [string] $Username,
        [Parameter(Mandatory)] [string] $TargetOU   # e.g., "OU=Finance,DC=lab,DC=local"
    )
    $user = Get-ADUser -Identity $Username
    Move-ADObject -Identity $user.DistinguishedName -TargetPath $TargetOU
    Write-Host "$Username moved to $TargetOU" -ForegroundColor Green
}

# Example:
# Move-UserToOU -Username 'david.smith' -TargetOU 'OU=Finance,DC=lab,DC=local'
