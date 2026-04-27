#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Audit and compliance queries for Active Directory.
    These mirror what security and compliance teams run regularly.
    Run individual queries as needed.
#>

Set-StrictMode -Version Latest

# ── Verify Lab Setup ──────────────────────────────────────────────────────────

Write-Host "`n=== Lab Verification ===" -ForegroundColor Cyan

# Confirm DC is running and domain is lab.local
Write-Host "`n[DC] Domain Controller info:"
Get-ADDomainController | Select-Object Name, Domain, Forest, IPv4Address

# List all OUs
Write-Host "`n[OUs] Organisational Units:"
Get-ADOrganizationalUnit -Filter * | Select-Object Name, DistinguishedName | Sort-Object Name

# List all enabled users
Write-Host "`n[Users] Enabled accounts:"
Get-ADUser -Filter { Enabled -eq $true } | Select-Object Name, SamAccountName | Sort-Object Name

# Verify IT_Admins membership
Write-Host "`n[Groups] Members of IT_Admins:"
Get-ADGroupMember -Identity 'IT_Admins' | Select-Object Name, SamAccountName

# Confirm GPO is linked to IT OU
Write-Host "`n[GPO] Policies linked to IT OU:"
Get-GPInheritance -Target 'OU=IT,DC=lab,DC=local' |
    Select-Object -ExpandProperty GpoLinks |
    Select-Object DisplayName, Enabled, Enforced

# ── Inactive Account Audit ────────────────────────────────────────────────────
# Security teams run this monthly to identify stale accounts — common attack vector.

Write-Host "`n=== Inactive Accounts (90+ days) ===" -ForegroundColor Cyan
$cutoff = (Get-Date).AddDays(-90)
Get-ADUser -Filter { LastLogonDate -lt $cutoff -and Enabled -eq $true } `
    -Properties LastLogonDate |
    Select-Object Name, SamAccountName, LastLogonDate |
    Sort-Object LastLogonDate

# ── Password Expiry Report ────────────────────────────────────────────────────
# Identify accounts with passwords expiring in the next 14 days.

Write-Host "`n=== Passwords Expiring Within 14 Days ===" -ForegroundColor Cyan
$domain       = Get-ADDefaultDomainPasswordPolicy
$maxAge       = $domain.MaxPasswordAge.Days
$warnDate     = (Get-Date).AddDays(14)
Get-ADUser -Filter { Enabled -eq $true -and PasswordNeverExpires -eq $false } `
    -Properties PasswordLastSet |
    Where-Object { $_.PasswordLastSet -and $_.PasswordLastSet.AddDays($maxAge) -le $warnDate } |
    Select-Object Name, SamAccountName, PasswordLastSet |
    Sort-Object PasswordLastSet

# ── Privileged Group Membership Audit ────────────────────────────────────────
# List all members of high-privilege groups. Review regularly for excess access.

Write-Host "`n=== Privileged Group Members ===" -ForegroundColor Cyan
$privilegedGroups = @('Domain Admins', 'Enterprise Admins', 'Schema Admins', 'IT_Admins')
foreach ($group in $privilegedGroups) {
    Write-Host "`n  $group :"
    try {
        Get-ADGroupMember -Identity $group -Recursive |
            Select-Object Name, objectClass |
            Sort-Object Name |
            Format-Table -AutoSize
    } catch {
        Write-Host "    (group not found or empty)" -ForegroundColor Gray
    }
}

# ── Accounts with Password Never Expires ──────────────────────────────────────
# Service accounts often have this set. Should be reviewed and documented.

Write-Host "`n=== Accounts: Password Never Expires ===" -ForegroundColor Cyan
Get-ADUser -Filter { PasswordNeverExpires -eq $true -and Enabled -eq $true } `
    -Properties PasswordNeverExpires |
    Select-Object Name, SamAccountName |
    Sort-Object Name

# ── Recently Created Accounts ─────────────────────────────────────────────────

Write-Host "`n=== Accounts Created in Last 30 Days ===" -ForegroundColor Cyan
$since = (Get-Date).AddDays(-30)
Get-ADUser -Filter { Created -ge $since } -Properties Created |
    Select-Object Name, SamAccountName, Created |
    Sort-Object Created -Descending
