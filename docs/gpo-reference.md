# Group Policy Reference — IT Security Policy

This document describes every setting configured in the `IT Security Policy` GPO and explains the security rationale behind each one.

GPO is linked to: `OU=IT,DC=lab,DC=local`

---

## Password Policy

**Path:** `Computer Configuration → Windows Settings → Security Settings → Account Policies → Password Policy`

| Setting | Value | Rationale |
|---------|-------|-----------|
| Minimum password length | 12 characters | NIST SP 800-63B recommends a minimum of 8 characters; 12 is a reasonable enterprise baseline that significantly increases brute-force resistance without creating usability friction |
| Password must meet complexity requirements | Enabled | Forces at least one uppercase letter, one lowercase letter, one digit, and one symbol. Prevents predictable patterns like `Password1` from satisfying a length-only requirement |
| Maximum password age | 90 days | Limits the window of exposure if a password is silently compromised. Shorter windows reduce risk; longer windows reduce support burden — 90 days is a common enterprise balance |
| Minimum password age | 1 day | Prevents users from cycling through passwords immediately to return to a favourite |
| Enforce password history | 10 passwords | Prevents reuse of recent passwords |

---

## Account Lockout Policy

**Path:** `Computer Configuration → Windows Settings → Security Settings → Account Policies → Account Lockout Policy`

| Setting | Value | Rationale |
|---------|-------|-----------|
| Account lockout threshold | 5 invalid attempts | Stops online brute-force attacks at 5 guesses. Low enough to deter attackers, high enough to avoid excessive support tickets from legitimate typos |
| Account lockout duration | 30 minutes | Auto-unlocks after 30 minutes, reducing help desk load for genuine mistakes while still inconveniencing an attacker |
| Reset account lockout counter after | 30 minutes | Resets the bad-attempt counter after 30 minutes of no failed attempts |

---

## Security Options

**Path:** `Computer Configuration → Windows Settings → Security Settings → Local Policies → Security Options`

| Setting | Value | Rationale |
|---------|-------|-----------|
| Interactive logon: Machine inactivity limit | 900 seconds (15 minutes) | Locks the screen automatically after 15 minutes of inactivity. Prevents an unattended logged-in session from being exploited by a physical intruder |
| Interactive logon: Display user information when session is locked | Do not display user information | Prevents an attacker from harvesting usernames from locked screens |
| Accounts: Rename administrator account | (site-specific) | Renaming the default `Administrator` account makes targeted attacks slightly harder — attackers expect this account name |

---

## Removable Storage Access

**Path:** `Computer Configuration → Administrative Templates → System → Removable Storage Access`

| Setting | Value | Rationale |
|---------|-------|-----------|
| All Removable Storage classes: Deny all access | Enabled | Blocks all USB storage devices (flash drives, external drives) from being read or written. Primary control against data exfiltration via removable media and against BadUSB-style attacks |

> This setting blocks storage-class USB devices but does not block USB keyboards, mice, or headsets — those use a different device class.

---

## Applying and Testing

```powershell
# Force immediate policy refresh on a target machine
gpupdate /force

# View currently applied policies and their source GPOs
gpresult /r

# Generate a full HTML GPO report for a specific user
gpresult /h C:\gpo-report.html /user alice.chen

# View all GPOs linked to an OU from the Domain Controller
Get-GPInheritance -Target 'OU=IT,DC=lab,DC=local'

# Confirm which GPO a specific setting comes from
Get-GPResultantSetOfPolicy -Computer $env:COMPUTERNAME -ReportType HTML -Path C:\rsop.html
```

---

## Mapping to CIS Benchmark

These settings map to the CIS Microsoft Windows Server 2022 Benchmark (Level 1):

| CIS Control | Setting | Status |
|-------------|---------|--------|
| 1.1.1 | Password History: 24 or more | Partially met (10) |
| 1.1.2 | Max Password Age: 365 or fewer days | Met (90) |
| 1.1.4 | Min Password Length: 14 or more | Partially met (12) |
| 1.2.1 | Lockout duration: 15 or more | Met (30) |
| 1.2.2 | Lockout threshold: 1–10 | Met (5) |
| 2.3.7.3 | Machine inactivity limit: 900 or fewer | Met (900) |

*This is a lab environment — production hardening should target full CIS Level 1 compliance.*
