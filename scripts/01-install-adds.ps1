#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Installs Active Directory Domain Services and Group Policy Management Console.
    Run this before promoting the server to a Domain Controller (02-promote-dc.ps1).
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Write-Host "`n[1/2] Installing AD DS role and management tools..." -ForegroundColor Cyan

Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

Write-Host "[2/2] Installing Group Policy Management Console (GPMC)..." -ForegroundColor Cyan

Install-WindowsFeature -Name GPMC

Write-Host "`nDone. Both features installed." -ForegroundColor Green
Write-Host "Next step: run 02-promote-dc.ps1 to create the domain." -ForegroundColor Yellow
