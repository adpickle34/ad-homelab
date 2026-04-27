# Troubleshooting Guide

Common issues encountered during this lab and their fixes.

---

## PowerShell: Prompts for `Name:` when creating users

**Symptom:** After running `New-ADUser`, PowerShell immediately prompts `Name:` interactively.

**Cause:** The `$password` variable was not defined before the `New-ADUser` commands executed. PowerShell fell into an interactive prompt loop.

**Fix:** Run the entire block in `scripts/03-build-org-structure.ps1` as a single unit. In PowerShell ISE, select all lines and press **F8**. In a regular PowerShell window, paste the full block and press **Enter** once. The `$password` variable must be set before any `New-ADUser` line runs.

---

## Cannot copy and paste into the Azure VM

**Symptom:** Ctrl+C / Ctrl+V does not work between your local machine and the VM.

**Cause:** RDP clipboard redirection is not enabled by default.

**Fix:**
1. Open the Remote Desktop app on your local machine
2. Enter the VM's public IP → **Show Options**
3. Click the **Local Resources** tab
4. Check **Clipboard** under Local devices and resources
5. Click **Connect**

If using the Azure portal browser console: download the `.rdp` file from `Connect → Download RDP File` and open it with the native Remote Desktop app. The browser console does not support full clipboard redirection.

---

## Promotion fails — DNS conflict

**Symptom:** The DC promotion wizard fails with a DNS-related error.

**Fix:** Before starting the promotion, set the VM's network adapter preferred DNS to `127.0.0.1`. This tells the server to use itself as DNS, which is required during promotion.

In PowerShell:
```powershell
$adapter = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' }
Set-DnsClientServerAddress -InterfaceIndex $adapter.IfIndex -ServerAddresses '127.0.0.1'
```

---

## Cannot RDP after domain join

**Symptom:** After joining a machine to `lab.local`, RDP login fails.

**Cause:** Windows defaults to local authentication. After a domain join, you must specify the domain.

**Fix:** At the RDP login screen, use the format `LAB\Administrator` (not just `Administrator`). For domain users, use `LAB\alice.chen` or `alice.chen@lab.local`.

---

## GPO not applying to the target machine

**Symptom:** Ran `gpupdate /force` but the policy settings are not taking effect.

**Fixes to try in order:**
1. Confirm the computer account is inside the correct OU in ADUC (not in the default `Computers` container)
2. Run `gpresult /r` to see which policies are applied and which are blocked
3. Confirm the GPO is linked and enabled: `Get-GPInheritance -Target 'OU=IT,DC=lab,DC=local'`
4. Restart the client machine — some Computer Configuration settings only apply at startup, not on `gpupdate`
5. Check for WMI filters or security filtering that may be blocking the GPO from applying to this user or computer

---

## User cannot log in after account creation

**Symptom:** Account was created but login fails.

**Checklist:**
- Confirm the account is enabled: `Get-ADUser -Identity alice.chen -Properties Enabled`
- If `ChangePasswordAtLogon` is `$true`, the user must change their password on first login — the temporary password alone will not grant full access
- Confirm the account is not locked out: `Get-ADUser -Identity alice.chen -Properties LockedOut`
- Confirm DNS on the client machine resolves `lab.local` — if it points to a public DNS server, domain authentication will fail

---

## Active Directory Users and Computers not visible

**Symptom:** ADUC does not appear in Server Manager Tools.

**Fix:**
```powershell
# Option 1 — open directly
dsa.msc

# Option 2 — install RSAT tools if missing
Add-WindowsFeature RSAT-ADDS
```

---

## `Get-GPInheritance` or `Get-GPO` not recognised

**Symptom:** GPO PowerShell cmdlets throw `not recognised as a cmdlet` errors.

**Fix:** Import the Group Policy module:
```powershell
Import-Module GroupPolicy
```

If the module is missing, install GPMC:
```powershell
Install-WindowsFeature -Name GPMC
```

---

## Promotion succeeds but DNS is not resolving after restart

**Symptom:** After the DC reboots, nslookup or domain lookups fail.

**Fix:** The DC's own network adapter DNS should now point to itself (`127.0.0.1` or the DC's static IP). Verify:
```powershell
Get-DnsClientServerAddress -AddressFamily IPv4
```
If it shows an external DNS (e.g., 8.8.8.8), update it:
```powershell
$adapter = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' }
Set-DnsClientServerAddress -InterfaceIndex $adapter.IfIndex -ServerAddresses '127.0.0.1'
```
