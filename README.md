# Active Directory Home Lab
**Windows Server 2025 · Azure · Identity & Access Management**

![Platform](https://img.shields.io/badge/platform-Windows%20Server%202025-0078D4)
![Cloud](https://img.shields.io/badge/cloud-Azure-0078D4?logo=microsoft-azure&logoColor=white)
![Cost](https://img.shields.io/badge/cost-%240-brightgreen)
![Time](https://img.shields.io/badge/time-3--5%20hours-yellow)
![Cert Alignment](https://img.shields.io/badge/cert%20alignment-Security%2B%20%7C%20AZ--104-orange)

Active Directory is the identity backbone of every enterprise Windows environment — and the most targeted system in ransomware and lateral movement attacks. This lab builds a fully functional AD domain from scratch, configures role-based access control, deploys Group Policy security controls, and practices the most common IT support and security operations workflows.

**Relevance to cloud security:** Hybrid environments sync on-premises AD to Microsoft Entra ID (formerly Azure AD). The same concepts — users, groups, OUs, conditional access — apply directly in the cloud. Understanding AD at this level is foundational to IAM design, Zero Trust architecture, and cloud security incident response.

---

## Lab Architecture

```
┌────────────────────────────────────────────────────────────────┐
│                        Domain: lab.local                        │
│                                                                  │
│  ┌─────────────────────┐        ┌───────────────────────────┐  │
│  │   Domain Controller  │        │        Client VM           │  │
│  │   Windows Server     │◄──────►│   Windows 10/11            │  │
│  │   2025 Datacenter    │        │   (domain-joined)          │  │
│  │                      │        │                            │  │
│  │  • AD DS (lab.local) │        │  • GPO enforcement test    │  │
│  │  • DNS Server        │        │  • User login validation   │  │
│  │  • GPMC              │        │  • gpupdate / gpresult     │  │
│  └─────────────────────┘        └───────────────────────────┘  │
│                                                                  │
│  OUs:     IT · Finance · HR · Sales · Computers                  │
│  Groups:  IT_Admins · Finance_Users · HR_Users · Sales_Users     │
│  Users:   alice.chen · bob.patel · carol.jones · david.smith     │
└────────────────────────────────────────────────────────────────┘
```

Deployed in **Azure** (Standard_B2s) using free tier credits. Runs identically in VirtualBox locally — see [Step 1](#step-1--provision-the-virtual-machine).

---

## Objectives

| # | Objective | Real-world application |
|---|-----------|------------------------|
| 1 | Promote Windows Server to Domain Controller | Every enterprise Windows environment starts here |
| 2 | Design OU structure by department | Enables targeted GPO application and delegation of control |
| 3 | Create users, security groups, and RBAC assignments | The mechanism behind every enterprise access decision |
| 4 | Configure Group Policy security controls | Centrally enforce password policy, screen lock, USB restrictions |
| 5 | Practice common help desk operations | Password resets, account unlocks, offboarding — top help desk ticket types |
| 6 | Run audit and compliance queries | Used by security teams for inactive account reviews and access audits |

---

## Environment & Tools

| Component | Details |
|-----------|---------|
| **OS** | Windows Server 2025 Datacenter (180-day evaluation) |
| **Cloud platform** | Azure — Standard_B2s (2 vCPU, 4 GB RAM) |
| **Local alternative** | Oracle VirtualBox — requires 8 GB RAM on host |
| **AD role** | Active Directory Domain Services (AD DS) |
| **Management tools** | Active Directory Users and Computers (ADUC), Group Policy Management Console (GPMC) |
| **Automation** | PowerShell — all steps include CLI equivalents |
| **Domain name** | lab.local |
| **Cost** | $0 — Azure free tier credits + evaluation licence |

---

## Step-by-Step Walkthrough

### Step 1 — Provision the Virtual Machine

**Option A — Azure (Recommended)**

No local hardware requirements. The VM runs in Azure; you connect via RDP.

1. Create a free account at `azure.microsoft.com/free`
2. Sign in to `portal.azure.com` → search **Virtual machines** → **Create**
3. Configure using the table below, then click **Review + Create**

| Setting | Value | Why |
|---------|-------|-----|
| Region | East US | Most available B2s capacity, lowest cost |
| Image | Windows Server 2025 Datacenter — Gen2 | Latest server OS with free 180-day evaluation |
| Size | Standard_B2s (2 vCPU, 4 GB RAM) | Smallest size that runs AD comfortably |
| Authentication | Password | Used for initial RDP login |
| Public inbound ports | Allow RDP (3389) | Required to connect remotely |
| OS disk | Standard SSD | Good performance, within free tier |

> **Cost tip:** Stop (do not delete) the VM between sessions. A B2s runs at ~$0.05/hr — stopping it pauses compute billing. Your $200 free credit covers weeks of intermittent use.

**Enable clipboard before connecting:** Open the Remote Desktop app → enter the VM's public IP → **Show Options → Local Resources → Clipboard**. Download the `.rdp` file from the Azure portal for best results — the browser console has limited clipboard support.

**Option B — VirtualBox (Local)**

Download [VirtualBox](https://www.virtualbox.org) and the Windows Server 2025 Evaluation ISO from the Microsoft Evaluation Center. Create a VM with 4 GB RAM and 60 GB disk. Minimum host requirement: 8 GB RAM, quad-core CPU with virtualisation enabled in BIOS.

---

### Step 2 — Install Active Directory Domain Services

RDP into the VM. Server Manager opens automatically on login.

**GUI:** `Manage → Add Roles and Features → Server Roles → Active Directory Domain Services → Add Features → Install`

**PowerShell:**

```powershell
# Install AD DS and management tools
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Install Group Policy Management Console (required for Step 5)
Install-WindowsFeature -Name GPMC
```

> Install GPMC now to avoid a mid-lab blocker. Without it, Group Policy Management will not appear in the Server Manager Tools menu.

Full script: [`scripts/01-install-adds.ps1`](scripts/01-install-adds.ps1)

---

### Step 3 — Promote the Server to a Domain Controller

Installing the AD DS role is not the same as creating a domain. Promotion creates the forest, the domain, and makes this server the authoritative DNS and identity server for the environment.

**GUI:** In Server Manager, click the yellow notification flag → **Promote this server to a domain controller** → **Add a new forest** → Root domain name: `lab.local` → set a DSRM password → **Install** (the server restarts automatically).

**PowerShell:**

```powershell
Import-Module ADDSDeployment

Install-ADDSForest `
    -DomainName            'lab.local' `
    -DomainNetBiosName     'LAB' `
    -InstallDns:$true `
    -SafeModeAdministratorPassword (ConvertTo-SecureString 'YourDSRMPassword!' -AsPlainText -Force) `
    -Force:$true
```

After the restart, this server owns `lab.local`. Every machine that joins the domain will trust it for authentication.

Full script: [`scripts/02-promote-dc.ps1`](scripts/02-promote-dc.ps1)

---

### Step 4 — Build the Organisational Structure

Open **Active Directory Users and Computers (ADUC)** from `Server Manager → Tools`.

**Organisational Units** divide the directory by department or function. GPOs linked to an OU apply automatically to every user and computer object inside it — this is the core mechanism of centralized policy management.

**Security Groups** enable role-based access control. Grant access to the group, not individual accounts. Add a user to a group and they inherit all group permissions instantly. Remove them and all access is revoked simultaneously. This is the practical implementation of least privilege at scale.

```powershell
# Create 5 OUs
New-ADOrganizationalUnit -Name "IT"        -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Finance"   -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "HR"        -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Sales"     -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Computers" -Path "DC=lab,DC=local"

# Create 4 department security groups
New-ADGroup -Name "IT_Admins"     -GroupScope Global -GroupCategory Security -Path "OU=IT,DC=lab,DC=local"
New-ADGroup -Name "Finance_Users" -GroupScope Global -GroupCategory Security -Path "OU=Finance,DC=lab,DC=local"
New-ADGroup -Name "HR_Users"      -GroupScope Global -GroupCategory Security -Path "OU=HR,DC=lab,DC=local"
New-ADGroup -Name "Sales_Users"   -GroupScope Global -GroupCategory Security -Path "OU=Sales,DC=lab,DC=local"
```

> Run the full user creation block in [`scripts/03-build-org-structure.ps1`](scripts/03-build-org-structure.ps1) as a **single block**. The `$password` variable must be defined before any `New-ADUser` commands execute or PowerShell will prompt interactively and fail.

Full script: [`scripts/03-build-org-structure.ps1`](scripts/03-build-org-structure.ps1)

---

### Step 5 — Configure Group Policy

Open **Group Policy Management** from `Server Manager → Tools`.

Right-click the IT OU → **Create a GPO in this domain and link it here** → name it `IT Security Policy` → right-click → **Edit**.

| Policy path | Setting | Value | Security rationale |
|-------------|---------|-------|--------------------|
| Computer Config → Windows Settings → Security → Account Policies → Password Policy | Minimum password length | 12 | Brute-force resistance |
| Computer Config → Windows Settings → Security → Account Policies → Password Policy | Password must meet complexity requirements | Enabled | Prevents dictionary attacks |
| Computer Config → Windows Settings → Security → Local Policies → Security Options | Interactive logon: Machine inactivity limit | 900 seconds | Prevents unattended session hijacking |
| Computer Config → Administrative Templates → System → Removable Storage Access | All removable storage classes: Deny all access | Enabled | Blocks USB-based data exfiltration |

**Test the GPO:** Join a second VM to `lab.local`, move its computer object into the IT OU, then run the following on the client:

```powershell
# Force immediate policy refresh
gpupdate /force

# Verify applied policies
gpresult /r
```

Log in as `alice.chen` and confirm the screen lock engages after 15 minutes of inactivity.

Full reference: [`docs/gpo-reference.md`](docs/gpo-reference.md)

---

### Step 6 — Common Help Desk Operations

These are the most frequent IT support tasks. Practice each one on the test accounts before an interview — you should be able to describe the exact command and why you do it that way.

**Reset a password (force change on next login)**
```powershell
Set-ADAccountPassword -Identity "bob.patel" -Reset `
    -NewPassword (ConvertTo-SecureString "NewPass@2026!" -AsPlainText -Force)
Set-ADUser -Identity "bob.patel" -ChangePasswordAtLogon $true
```

**Unlock a locked account**
```powershell
Unlock-ADAccount -Identity "carol.jones"
```

**Offboard a departing employee** (disable, not delete — preserves group memberships and audit history)
```powershell
Disable-ADAccount -Identity "david.smith"
```

**Find all disabled accounts**
```powershell
Search-ADAccount -AccountDisabled | Select-Object Name, SamAccountName
```

Full script: [`scripts/04-helpdesk-tasks.ps1`](scripts/04-helpdesk-tasks.ps1)

---

## Verification

Run these commands on the Domain Controller to confirm the lab is fully functional:

| Check | Command | Expected result |
|-------|---------|----------------|
| DC is running | `Get-ADDomainController` | Returns DC info including forest `lab.local` |
| All OUs exist | `Get-ADOrganizationalUnit -Filter *` | Lists all 5 OUs |
| Users are enabled | `Get-ADUser -Filter {Enabled -eq $true}` | Lists 4 test accounts |
| Group memberships | `Get-ADGroupMember -Identity IT_Admins` | Returns `alice.chen` |
| GPO is linked | `Get-GPInheritance -Target 'OU=IT,DC=lab,DC=local'` | Shows `IT Security Policy` |

Audit queries: [`scripts/05-audit-queries.ps1`](scripts/05-audit-queries.ps1)

---

## Key Takeaways

**Identity is the perimeter.** In modern enterprise environments — especially hybrid and cloud — the user account is the most critical attack surface. A single compromised privileged AD account can cascade to full domain takeover. This lab builds the foundational knowledge needed to understand, defend, and audit that surface.

**RBAC at scale.** Security groups make access control auditable across thousands of users. The principle of least privilege is applied at the group level — consistent, reviewable, and easy to revoke.

**GPO as a security control plane.** Group Policy enforces security baselines across every machine in scope without manual intervention. Password policy, screen lock, USB restriction — all centrally managed and verifiable.

**The on-premises to cloud bridge.** Every concept in this lab has a direct Entra ID equivalent:

| On-premises AD | Microsoft Entra ID (Azure AD) |
|----------------|-------------------------------|
| Organisational Unit | Administrative Unit |
| Security Group | Security Group / Entra role |
| Group Policy Object | Conditional Access Policy / Intune Configuration Profile |
| Domain join | Entra join / Hybrid Entra join |
| DSRM password | Break-glass account |
| `Disable-ADAccount` | Revoke sign-in sessions + disable account |
| `Search-ADAccount -AccountDisabled` | Entra ID Access Reviews |

---

## Troubleshooting

See [`docs/troubleshooting.md`](docs/troubleshooting.md) for a full list of issues and fixes.

---

## Skills Demonstrated

`Active Directory` · `Windows Server 2025` · `PowerShell` · `Group Policy` · `IAM / RBAC` · `Security Baseline Configuration` · `Azure` · `Identity Lifecycle Management` · `Audit & Compliance Reporting` · `Help Desk Operations`

---

*Part of a hands-on cybersecurity portfolio targeting cloud security and identity & access management roles.*
