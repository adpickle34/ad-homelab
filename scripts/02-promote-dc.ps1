#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Promotes this Windows Server to a Domain Controller for a new forest (lab.local).
    The server will restart automatically when promotion completes.

.NOTES
    Run AFTER 01-install-adds.ps1.
    Store your DSRM password somewhere secure — it is only needed for disaster recovery.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module ADDSDeployment

$dsrmPassword = Read-Host -Prompt 'Set DSRM (Directory Services Restore Mode) password' -AsSecureString

Write-Host "`nPromoting server to Domain Controller for lab.local..." -ForegroundColor Cyan
Write-Host "The server will restart automatically when complete." -ForegroundColor Yellow

Install-ADDSForest `
    -DomainName                    'lab.local' `
    -DomainNetBiosName             'LAB' `
    -DomainMode                    'WinThreshold' `
    -ForestMode                    'WinThreshold' `
    -InstallDns:$true `
    -SafeModeAdministratorPassword $dsrmPassword `
    -Force:$true

# The server restarts automatically — code below this line does not execute during first run.
Write-Host "Promotion complete. Server is restarting." -ForegroundColor Green
