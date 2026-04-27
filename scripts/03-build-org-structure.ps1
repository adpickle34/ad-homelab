#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Creates the full organisational structure for lab.local:
      - 5 Organisational Units (IT, Finance, HR, Sales, Computers)
      - 4 Security Groups (one per department)
      - 4 User accounts (one per department), each added to their department group

.NOTES
    Run AFTER the server has been promoted to a Domain Controller and restarted.
    IMPORTANT: Run this entire script as a single block. The $password variable
    must be defined before any New-ADUser call executes.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ── Organisational Units ─────────────────────────────────────────────────────

Write-Host "`n[1/3] Creating Organisational Units..." -ForegroundColor Cyan

$ous = @('IT', 'Finance', 'HR', 'Sales', 'Computers')
foreach ($ou in $ous) {
    New-ADOrganizationalUnit -Name $ou -Path 'DC=lab,DC=local'
    Write-Host "  OU created: $ou"
}

# ── Security Groups ───────────────────────────────────────────────────────────

Write-Host "`n[2/3] Creating Security Groups..." -ForegroundColor Cyan

$groups = @(
    @{ Name = 'IT_Admins';     OU = 'IT'      },
    @{ Name = 'Finance_Users'; OU = 'Finance'  },
    @{ Name = 'HR_Users';      OU = 'HR'       },
    @{ Name = 'Sales_Users';   OU = 'Sales'    }
)

foreach ($g in $groups) {
    New-ADGroup `
        -Name          $g.Name `
        -GroupScope    Global `
        -GroupCategory Security `
        -Path          "OU=$($g.OU),DC=lab,DC=local"
    Write-Host "  Group created: $($g.Name)"
}

# ── Users ─────────────────────────────────────────────────────────────────────

Write-Host "`n[3/3] Creating User Accounts..." -ForegroundColor Cyan

# Define once — all test users share the same initial password for lab simplicity
$password = ConvertTo-SecureString 'Welcome@2026!' -AsPlainText -Force

$users = @(
    @{ Name = 'alice.chen';   Given = 'Alice'; Sur = 'Chen';   OU = 'IT';      Group = 'IT_Admins'     },
    @{ Name = 'bob.patel';    Given = 'Bob';   Sur = 'Patel';  OU = 'Finance'; Group = 'Finance_Users' },
    @{ Name = 'carol.jones';  Given = 'Carol'; Sur = 'Jones';  OU = 'HR';      Group = 'HR_Users'      },
    @{ Name = 'david.smith';  Given = 'David'; Sur = 'Smith';  OU = 'Sales';   Group = 'Sales_Users'   }
)

foreach ($u in $users) {
    New-ADUser `
        -Name              $u.Name `
        -GivenName         $u.Given `
        -Surname           $u.Sur `
        -SamAccountName    $u.Name `
        -UserPrincipalName "$($u.Name)@lab.local" `
        -Path              "OU=$($u.OU),DC=lab,DC=local" `
        -AccountPassword   $password `
        -Enabled           $true

    Add-ADGroupMember -Identity $u.Group -Members $u.Name
    Write-Host "  User created: $($u.Name) → $($u.Group)"
}

Write-Host "`nOrganisational structure complete." -ForegroundColor Green
Write-Host "Next step: configure Group Policy in Group Policy Management (Server Manager → Tools)." -ForegroundColor Yellow
