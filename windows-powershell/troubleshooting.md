# Troubleshooting saviors — when Windows says no

Each problem follows the same shape: **what you see**, the **first check** (under a minute, finds the cause most of the time), then the **fix**. The expected outputs show the healthy state and the broken state side by side, so you know which one you are looking at. Sections marked **[Windows only]** use cmdlets that exist only on Windows — they are the reason to run these checks on the Windows machine itself, not from PowerShell on Linux.

## The first 60 seconds — the triage that fits every problem

Before diving into any section below, run these four. They answer the four questions that rule out half of all problems: is the machine up, is the disk full, is it out of memory, is the service running?

```powershell
Get-Date; Get-PSDrive -PSProvider FileSystem | Format-Table Name, Free -AutoSize
Get-Process | Sort-Object CPU -Descending | Select-Object -First 3 Name, CPU
Get-Service <service-name> | Format-Table Name, Status, StartType -AutoSize
```

If all four look healthy, the problem is almost never the machine — it is the app, the config, or the network. That alone saves an hour of looking in the wrong place.

---

## 1. "There is not enough space on the disk" — the disk is full

**What you see:** writes fail, apps crash, updates refuse to install, and the error says there is not enough space.

**First check:**

```powershell
Get-PSDrive -PSProvider FileSystem
Get-Volume   # [Windows only]
```

Broken **[Windows only]**:

```
PS> Get-Volume

DriveLetter FriendlyName FileSystemType DriveType HealthStatus SizeRemaining      Size
----------- ------------ -------------- --------- ------------ -------------      ----
C           Windows      NTFS           Fixed     Healthy         120.50 MB  237.40 GB
```

120 MB free on a 237 GB drive: full. Healthy is anything under 80% used.

**Find what ate it:**

```powershell
# The 10 biggest folders under your home, largest first:
Get-ChildItem $env:USERPROFILE -Directory | ForEach-Object { $size = (Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; [PSCustomObject]@{ Folder = $_.Name; SizeGB = [math]::Round($size / 1GB, 2) } } | Sort-Object SizeGB -Descending | Select-Object -First 10
```

Usual culprits, in order: `Downloads` and `Desktop` (forgotten installers and videos), `AppData\Local\Temp` (temporary files), Docker Desktop's data (`C:\ProgramData\DockerDesktop`), Windows Update leftovers, and a runaway app writing a giant log.

**Fix:**

```powershell
Remove-Item $env:TEMP\* -Recurse -Force -ErrorAction SilentlyContinue   # [careful] empty the temp folder
# Windows Update cleanup (needs admin, takes a few minutes):
Dism.exe /Online /Cleanup-Image /StartComponentCleanup   # [careful]
# Then delete the actual culprit, once you know which folder it is:
Remove-Item C:\Logs\huge-old.log -WhatIf   # look first — remove -WhatIf only when you are sure
```

Never delete a file just because it is big — check what it is first (`Get-Content -Tail 5`, `Get-Item`). Deleting a database file or a live log a running process is writing to makes things worse, not better.

---

## 2. The machine is slow or unresponsive — high CPU or out of memory

**What you see:** clicks take seconds, the fan is loud, Task Manager shows 100% CPU or memory.

**First check:**

```powershell
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name, Id, CPU, WorkingSet
Get-CimInstance Win32_OperatingSystem | Select-Object FreePhysicalMemory, TotalVisibleMemorySize   # [Windows only]
```

Broken (CPU) **[real run shape]**:

```
Name        Id   CPU       WorkingSet
----        --   ---       ----------
runaway   4567 456.20     125829120
chrome    2341  12.40     524288000
```

One process at 456 seconds of CPU is using several cores by itself — that is the culprit, and the list names it.

Broken (memory) **[Windows only]**:

```
TotalVisibleMemorySize FreePhysicalMemory
---------------------- ------------------
              16777216              40960
```

16 GB total, 40 MB free: genuinely out of memory.

**Fix:**

```powershell
Stop-Process -Id 4567              # [careful] ask the runaway process to stop
Stop-Process -Id 4567 -Force       # [careful] force it, only if the polite stop did not work
Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 2; StartTime = (Get-Date).AddHours(-1) } -MaxEvents 10   # [Windows only] what was failing while it was slow?
```

Then fix the cause, not just the symptom: a loop in the code, a job that should run once an hour running once a minute, or a machine that simply needs more memory. Stopping the process buys time; it does not fix the reason it ran away.

---

## 3. A service will not start

**What you see:** `Start-Service nginx` returns an error, or the service shows `Stopped` when it should be `Running`.

**First check [Windows only]:**

```powershell
Get-Service nginx | Format-Table Name, Status, StartType -AutoSize
Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Service Control Manager'; StartTime = (Get-Date).AddMinutes(-10) } -MaxEvents 10
```

Broken:

```
PS> Get-Service nginx

Status   Name               DisplayName
------   ----               -----------
Stopped  nginx              nginx Web Server

PS> Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Service Control Manager'; StartTime = (Get-Date).AddMinutes(-10) } -MaxEvents 5

TimeCreated          Id LevelDisplayName Message
-----------          -- ---------------- -------
12/23/2026 09:30:02 7000 Error            The nginx service failed to start due to the following error: The service did not respond to the start or control request in a timely fashion.
```

The event log is the answer: the service timed out starting. The most common reasons are a config error (the log names the file and line), a port already in use, or a missing dependency — another service it needs that is not running.

**Fix:**

```powershell
Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 80   # [Windows only] who owns port 80?
Get-Service | Where-Object { $_.Status -eq 'Stopped' -and $_.StartType -eq 'Automatic' }   # [Windows only] services that should be running but are not
# Test the config before starting — nginx example:
nginx -t
Start-Service nginx   # [careful] try again
```

The habit to keep: always test the config *before* restarting a service. A restart with a broken config takes a working service down.

---

## 4. "Connection refused" — nothing is listening on that port

**What you see:** `Invoke-WebRequest` or your browser says the connection was refused, but the machine itself is up.

**First check [Windows only]:**

```powershell
Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 5000
Test-NetConnection -ComputerName localhost -Port 5000
```

Broken:

```
PS> Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 5000
PS> Test-NetConnection -ComputerName localhost -Port 5000

ComputerName     : localhost
RemotePort       : 5000
TcpTestSucceeded : False
```

Empty output from `Get-NetTCPConnection` means nothing is listening on 5000 at all. The app is not running — this is not a firewall problem. (If it *did* show the port, the problem is the firewall or the bind address; see #5.)

**Fix:**

```powershell
Get-Service myapp | Format-Table Name, Status -AutoSize   # [Windows only] is it supposed to be running?
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'myapp'; StartTime = (Get-Date).AddMinutes(-10) } -MaxEvents 10   # [Windows only] why did it stop?
Start-Service myapp   # [careful] start it
Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 5000   # [Windows only] confirm it is listening now
```

---

## 5. It works on the machine but not from outside — firewall or bind address

**What you see:** `Invoke-WebRequest http://localhost:5000` on the machine works. From your laptop, the same address times out or is refused.

**First check [Windows only]:**

```powershell
Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 5000 | Select-Object LocalAddress, LocalPort
Get-NetFirewallRule -Enabled True | Where-Object { $_.DisplayName -like "*5000*" }   # is there a rule for this port?
```

Broken (bind address):

```
LocalAddress LocalPort
------------ ---------
127.0.0.1         5000
```

`127.0.0.1:5000` means "localhost only" — the app never offered itself to the outside world. Compare with healthy:

```
LocalAddress LocalPort
------------ ---------
0.0.0.0           5000
```

Broken (firewall): the connection list shows `0.0.0.0:5000` (listening, reachable) but there is no firewall rule for port 5000, so Windows Firewall drops the traffic anyway.

**Fix:**

```powershell
# Bind address: start the app on all interfaces (app-specific — for example):
#   python app.py --host 0.0.0.0
#   or set the bind address in its config to 0.0.0.0
# Firewall: allow the port (needs admin):
New-NetFirewallRule -DisplayName "Allow app 5000" -Direction Inbound -LocalPort 5000 -Protocol TCP -Action Allow   # [careful] opens the port — prefer your IP if you can
```

---

## 6. "Access is denied"

**What you see:** a file or folder refuses you, or a command fails with "Access is denied".

**First check:**

```powershell
Get-Acl .\the-file | Format-List   # [Windows only] who may do what to this file?
whoami
# And the question that answers half of these: is this PowerShell running as Administrator?
# Look at the window title — it says "Administrator: Windows PowerShell" when it is.
```

Broken:

```
PS> Remove-Item C:\Windows\System32\drivers\etc\hosts
Remove-Item : Access to the path 'C:\Windows\System32\drivers\etc\hosts' is denied.
```

**Fix:**

```powershell
# 1. Run PowerShell as Administrator: right-click the icon -> "Run as administrator", then try again.
# 2. If it is a file you own but cannot write to, check its attributes:
Get-Item .\the-file | Select-Object Attributes
Set-ItemProperty .\the-file -Name IsReadOnly -Value $false   # [careful] clear the read-only flag
# 3. If it is someone else's file, take ownership only when you should have it:
takeown /F C:\path\file   # [careful] [Windows only] makes you the owner
icacls C:\path\file /grant saha:F   # [careful] [Windows only] gives you full control
```

Never fix a permission problem by giving `Everyone` full control. It works, and it leaves the file open to everything on the machine — including anything that breaks in later. Find the right owner and the right permission instead.

---

## 7. The script will not run — execution policy

**What you see:** a `.ps1` file refuses to run, even though you wrote it yourself.

**First check:**

```powershell
Get-ExecutionPolicy -List
```

Broken:

```
PS> .\script.ps1
.\script.ps1 : File C:\Users\saha\script.ps1 cannot be loaded because running scripts is disabled on this system.
For more information, see about_Execution_Policies.
```

And the policy list shows `Restricted` at `LocalMachine` or `CurrentUser`.

**Fix:**

```powershell
# Your own scripts, from now on:
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser   # [careful] your scripts run; downloads need a signature
# One downloaded file, right now:
Unblock-File .\script.ps1   # [careful] then run it again
# One run only, without changing anything permanently:
pwsh -ExecutionPolicy Bypass -File .\script.ps1   # [careful] use only for a script you trust and have read
```

`Bypass` turns the protection off for one run. It is the quick fix people reach for — and the one that teaches nothing. `RemoteSigned` is the answer you keep.

---

## 8. DNS fails — names do not resolve, but IPs work

**What you see:** `Test-Connection 8.8.8.8` works, `Test-Connection google.com` says the name could not be resolved. The internet is fine; name lookup is broken.

**First check [Windows only]:**

```powershell
Test-Connection -ComputerName 8.8.8.8 -Count 2
Test-Connection -ComputerName google.com -Count 2
Resolve-DnsName google.com
Get-DnsClientServerAddress
```

Broken:

```
PS> Test-Connection -ComputerName 8.8.8.8 -Count 2
# ... replies, 0% loss
PS> Test-Connection -ComputerName google.com -Count 2
Test-Connection : Testing connection to computer 'google.com' failed: Name or service not known
PS> Get-DnsClientServerAddress

InterfaceAlias ServerAddresses
-------------- ---------------
Ethernet       {10.0.0.2}
```

The DNS server `10.0.0.2` does not answer — it may be a dead company DNS server, or a leftover from an old network.

**Fix:**

```powershell
# Try a public DNS server directly, to confirm the diagnosis:
Resolve-DnsName google.com -Server 8.8.8.8   # [Windows only] if this answers, the machine's DNS config is the problem
# Then fix the DNS server in the network adapter settings (or the DHCP config that hands it out),
# and clear the local cache:
ipconfig /flushdns
```

---

## 9. A file will not delete — it is locked by another program

**What you see:** `Remove-Item` says the file is in use, or Explorer says "the action can't be completed because the file is open in another program".

**First check:**

```powershell
Remove-Item C:\Logs\app.log
# The error names the problem, not the program. Find who holds it:
Get-Process | Where-Object { $_.MainWindowTitle -like "*app*" }   # a visible program?
# For a sure answer, use Sysinternals Handle (download once, keep it in your tools folder):
handle.exe C:\Logs\app.log
```

Broken:

```
PS> handle.exe C:\Logs\app.log

Nthandle v5.0 - Handle viewer
------------------------------------------------------------------------------
nginx.exe pid: 1234 type: File  C:\Logs\app.log
```

The file is open in `nginx.exe`, process 1234. Deleting it while the process holds it will fail — Windows, unlike Linux, does not let you delete an open file at all.

**Fix:**

```powershell
Stop-Service nginx; Remove-Item C:\Logs\app.log; Start-Service nginx   # [careful] stop the holder, delete, start again
# Better, next time: empty the file instead of deleting it, while the process runs:
Clear-Content C:\Logs\app.log   # [careful] truncates the file to zero bytes, same file, no restart needed
```

`Clear-Content` is the one to remember: it empties a live log without disturbing the process writing to it.

---

## 10. Remote PowerShell fails — "WinRM cannot complete the operation"

**What you see:** `Enter-PSSession -ComputerName server01` fails, even though the server is up and you can ping it.

**First check:**

```powershell
Test-WSMan -ComputerName server01   # [Windows only] does the server answer WinRM at all?
Test-NetConnection -ComputerName server01 -Port 5985   # [Windows only] is the WinRM port open?
```

Broken:

```
PS> Test-WSMan -ComputerName server01
Test-WSMan : <f:WSManFault xmlns:f="http://schemas.microsoft.com/wbem/wsman/1/wsmanfault" Code="2150859046" Machine="saha-laptop"><f:Message>The client cannot connect to the destination specified in the request.
```

**Fix (on the target server, once, as admin):**

```powershell
Enable-PSRemoting -Force   # [careful] turns WinRM on and opens the firewall for it
# Then, from your machine:
Enter-PSSession -ComputerName server01   # an interactive session on the remote machine (exit to leave)
Invoke-Command -ComputerName server01 -ScriptBlock { Get-Service nginx }   # run one command there, get the result back
# If the server is not on your domain, add it to trusted hosts first:
Set-Item WSMan:\localhost\Client\TrustedHosts -Value "server01" -Force   # [careful] only for machines you trust
```

---

## The mindset, in one paragraph

Almost every Windows problem is one of five things: no disk, no memory, not running, not listening, or no permission — plus the two PowerShell specials, execution policy and WinRM. The triage at the top of this file tells you which one in a minute. The sections above then tell you exactly where to look next — and the expected outputs tell you when you have found it, because the broken output looks different from the healthy one, and now you know what both look like.
