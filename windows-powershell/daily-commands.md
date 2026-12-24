# Daily PowerShell commands — the cheat sheet

Every command has three things: **what it does in plain English**, the command itself, and **what you should see** — so you can tell normal from broken at a glance. Outputs marked **[real run]** were actually run (PowerShell 7.4.6); outputs marked **[Windows only]** are typical Windows outputs for cmdlets that do not exist outside Windows. Your numbers will differ, the shape will not.

Two things to know before the first command:

- A **cmdlet** (pronounced "command-let") is PowerShell's name for a command. They are always `Verb-Noun`: `Get-Process`, `Stop-Service`, `Copy-Item`. The verb tells you what it does, the noun tells you what it does it to.
- The **pipeline** `|` sends one command's output into the next — same idea as Linux, and it is how almost everything in PowerShell is done. Objects flow through it, not just text, which is why you can sort and filter without re-parsing anything.

A note on the prompt: `PS>` means "run as your normal user". `[careful]` means the command changes or deletes something: read twice, then run.

---

## 1. Where am I, who am I, what is this machine?

```powershell
Get-Location              # which folder you are standing in (pwd works too, on Windows)
whoami                    # your username
$env:USERNAME             # your username, the PowerShell way
hostname                  # this machine's name
$PSVersionTable           # which PowerShell this is, and which OS it runs on
Get-Date                  # current date and time
Get-Date -Format "yyyy-MM-dd HH:mm"   # the same, short and readable
Get-ComputerInfo          # [Windows only] CPU, memory, OS version — the whole machine at once
```

Expected output:

```
PS> Get-Location

Path
----
C:\Users\saha

PS> whoami
saha

PS> $PSVersionTable.PSVersion

Major Minor Patch
----- ----- -----
7     4     6

PS> Get-Date -Format "yyyy-MM-dd HH:mm"
2026-12-24 09:49
```

`Get-Date` on its own prints a whole table of details (day, month, ticks, and more) — useful, but noisy. `Get-Date -Format ...` is the one you want in a script or a note.

---

## 2. Moving around and looking at files

```powershell
Get-ChildItem                  # list this folder (ls and dir work too, on Windows)
Get-ChildItem -Force           # including hidden files
Get-ChildItem -Recurse -Filter *.log   # every .log file under this folder, and below it
Get-ChildItem | Sort-Object Length -Descending | Select-Object -First 5   # the 5 biggest files here
Set-Location C:\Logs           # go to a folder (cd works too, on Windows)
Set-Location ..                # go up one folder
Set-Location ~                 # go home
Set-Location -                # go back to the folder you were just in (PowerShell 7)
Test-Path .\app.py             # does this file exist? (True / False)
Get-Item .\app.py              # details of one file: size, dates, attributes
```

Expected output **[real run]**:

```
PS> Get-ChildItem -Name | Select-Object -First 8
ansible
arch
cloudformation
docker
helm
kubernetes
linux
terraform

PS> Get-Item .\linux\README.md | Format-List Name, Length, LastWriteTime

Name          : README.md
Length        : 2587
LastWriteTime : 12/23/2026 23:45:21
```

How to read it: `Length` is the size in bytes. `LastWriteTime` is when the file last changed — the fastest way to find the file that just changed is to sort by it: `Get-ChildItem | Sort-Object LastWriteTime -Descending`.

---

## 3. Reading files

```powershell
Get-Content notes.txt              # print the whole file (cat and type work too, on Windows)
Get-Content notes.txt -TotalCount 20    # first 20 lines
Get-Content notes.txt -Tail 20          # last 20 lines
Get-Content app.log -Tail 20 -Wait      # follow a log live — new lines appear as they are written (Ctrl+C to stop)
(Get-Content app.log).Count        # how many lines
Select-String "error" app.log      # lines containing "error"
Select-String -Path app.log -Pattern "error" -CaseSensitive:$false   # ignoring case
Select-String -Path *.log -Pattern "TODO" -Recurse   # search every file under this folder
```

Expected output **[real run]**:

```
PS> Get-Content .\linux\README.md -TotalCount 3
# Linux — daily commands and troubleshooting saviors

The folder every other folder in this repo quietly depends on. Docker, Kubernetes, Ansible, Terraform and CloudFormation all run *on* a Linux server — and when something goes wrong, the fix is usually a Linux command, not a tool command.

PS> Select-String -Path .\linux\README.md -Pattern "safety"

linux/README.md:19:## The three safety rules
```

`Select-String` shows `file:line-number: matching line` — the same shape as Linux `grep`. `Get-Content -Tail 20 -Wait` is the PowerShell twin of Linux `tail -f`, and it is the single most-used troubleshooting command there is: start it in one window, reproduce the problem in another, and watch the error appear live.

---

## 4. Text power tools — the pipeline

The pipeline `|` sends one command's output into the next. In PowerShell the things flowing through it are **objects** with named properties — so instead of cutting text apart, you name the property you want:

```powershell
Get-Process | Where-Object { $_.CPU -gt 10 }        # processes using more than 10 seconds of CPU
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5   # the 5 hungriest processes
Get-Content access.log | ForEach-Object { ($_ -split " ")[0] } | Group-Object | Sort-Object Count -Descending | Select-Object -First 5   # top 5 IP addresses in a web log
Get-ChildItem -Recurse -File | Measure-Object Length -Sum   # total size of every file under here
Get-ChildItem -Recurse -File | Group-Object Extension | Sort-Object Count -Descending   # how many files of each type
"hello world" -replace "world", "PowerShell"   # replace text in a string
Get-Content file.txt | Select-String "error" | Measure-Object -Line   # how many matching lines
```

Expected output **[real run]**:

```
PS> Get-Process | Sort-Object CPU -Descending | Select-Object -First 3 Name, Id, CPU

Name        Id   CPU
----        --   ---
hatch      706 18.72
pwsh      2464  0.80
hatch-execd 739  0.37
```

The pattern to memorise is `... | Sort-Object <thing> -Descending | Select-Object -First 5`. It turns any list into a ranked top-5: processes by CPU, files by size, log lines by count, anything. `$_` means "the thing currently flowing through the pipeline" — it only makes sense inside `Where-Object` and `ForEach-Object`, and you will see it everywhere.

---

## 5. Files and folders — creating, copying, moving, deleting

```powershell
New-Item -ItemType Directory -Path .\projects\demo -Force   # make folders (-Force makes parents too, and does not complain if it exists)
New-Item -ItemType File -Path .\notes.txt                   # create an empty file
Copy-Item app.py app.py.bak                                 # copy a file
Copy-Item -Recurse folder\ backup\                          # copy a folder and everything in it
Move-Item old.txt new.txt                                   # rename, or move to another folder
Remove-Item file.txt                                        # [careful] delete a file — no recycle bin, no undo
Remove-Item -Recurse folder\                                # [careful] delete a folder and everything in it
Remove-Item file.txt -WhatIf                                # show what WOULD be deleted, without doing it — the safe version
New-Item -ItemType SymbolicLink -Path .\app -Target C:\opt\app\current   # a shortcut (symlink) pointing at another path
Compress-Archive -Path folder\ -DestinationPath backup.zip  # pack a folder into a zip
Expand-Archive -Path backup.zip -DestinationPath .\         # unpack it
```

There is no undo for `Remove-Item`. The two habits that save people: `-WhatIf` when you are unsure, and `Move-Item file.txt $env:TEMP\` instead of `Remove-Item` when you want it gone but might change your mind.

---

## 6. Permissions and running as admin — who can do what

```powershell
Get-Acl .\app.py | Format-List     # [Windows only] who may read, write and run this file
icacls .\app.py                    # [Windows only] the same, in the old command-line spelling
whoami /priv                      # [Windows only] what rights your account actually has right now
# Run PowerShell as Administrator: right-click the PowerShell icon -> "Run as administrator".
# A script that needs admin rights will fail with "Access is denied" without it — that is the fix.
```

**Execution policy** — the thing that stops scripts from running:

```powershell
Get-ExecutionPolicy                # what is the current policy?
Get-ExecutionPolicy -List          # the policy at every scope (MachinePolicy, UserPolicy, Process, CurrentUser, LocalMachine)
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser   # [careful] allow your own scripts, and downloaded ones only if signed
Unblock-File .\script.ps1          # [careful] unblock one downloaded script file
```

Expected output **[real run]** (on Linux, where the policy is Unrestricted; on a normal Windows machine it is usually `Restricted` or `RemoteSigned`):

```
PS> Get-ExecutionPolicy -List

Scope         ExecutionPolicy
-----         ---------------
MachinePolicy Unrestricted
UserPolicy    Unrestricted
Process       Unrestricted
CurrentUser   Unrestricted
LocalMachine  Unrestricted
```

The policies, plain: `Restricted` = no scripts at all (the Windows default — type commands, do not run `.ps1` files). `RemoteSigned` = your own scripts run, downloaded scripts need a signature (the usual sensible choice). `Unrestricted` = everything runs, with a warning for downloads. `AllSigned` = every script needs a signature. The error you will meet most:

```
PS> .\script.ps1
.\script.ps1 : File C:\Users\saha\script.ps1 cannot be loaded because running scripts is disabled on this system.
```

That is not a bug — it is the execution policy. The fix is `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` (or `Unblock-File` for one downloaded file). See troubleshooting #7.

---

## 7. Disk — is there space, and what is eating it?

```powershell
Get-PSDrive -PSProvider FileSystem   # every drive, with used and free space
Get-Volume                           # [Windows only] every volume: size, free space, health, file system
Get-CimInstance Win32_LogicalDisk    # [Windows only] drives the old way, with DeviceID, Size and FreeSpace
Get-ChildItem C:\ -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum   # total size of everything (slow on a big drive)
Get-ChildItem C:\Users\saha -Directory | ForEach-Object { $size = (Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; [PSCustomObject]@{ Folder = $_.Name; SizeGB = [math]::Round($size / 1GB, 2) } } | Sort-Object SizeGB -Descending | Select-Object -First 10   # the 10 biggest folders under your home
```

Expected output **[real run]**:

```
PS> Get-PSDrive -PSProvider FileSystem

Name Used       Free
---- ----       ----
/    54116352 7998947328
Temp        0  536870912
```

And on Windows, `Get-Volume` **[Windows only]** looks like this:

```
PS> Get-Volume

DriveLetter FriendlyName FileSystemType DriveType HealthStatus SizeRemaining      Size
----------- ------------ -------------- --------- ------------ -------------      ----
C           Windows      NTFS           Fixed     Healthy          42.18 GB  237.4 GB
D           Data         NTFS           Fixed     Healthy         120.5 GB  500.0 GB
```

The column to watch is `SizeRemaining` (or `Free` in `Get-PSDrive`). Under 80% used is calm, 80–90% is "clean up soon", over 90% is "do it today", 100% is "things are already breaking".

---

## 8. Processes — what is running, and how to stop it

```powershell
Get-Process                        # every process: name, ID, CPU, memory
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10   # the 10 hungriest by CPU
Get-Process | Sort-Object WorkingSet -Descending | Select-Object -First 10   # the 10 hungriest by memory
Get-Process -Name python           # just the python processes
Get-Process -Id 1234               # one process, by its ID
Stop-Process -Id 1234              # [careful] stop it
Stop-Process -Name runaway -Force  # [careful] stop by name, forcing it — only when the polite one did not work
Start-Process notepad.exe          # start a program
```

Expected output **[real run]**:

```
PS> Get-Process -Id $PID | Format-Table Name, Id, WS -AutoSize

Name   Id        WS
----   --        --
pwsh 2500 170491904
```

How to read it: `WS` (WorkingSet) is the memory the process is actually using, in bytes — 170,491,904 bytes is about 163 MB. `CPU` is total processor seconds used since the process started, not a percentage: a process at 380 seconds of CPU that started a minute ago is burning 6 cores. A process that will not stop with `Stop-Process` needs `-Force`; a process that keeps coming back is being restarted by a service — stop the service, not the process.

---

## 9. Memory and CPU

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object TotalVisibleMemorySize, FreePhysicalMemory   # [Windows only] memory in KB
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, LoadPercentage   # [Windows only] CPU model, cores, current load
Get-Counter '\Memory\Available MBytes'          # [Windows only] free memory, right now
Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 3   # [Windows only] CPU usage, 3 samples
Get-Process | Measure-Object WorkingSet -Sum    # total memory used by all processes
```

Expected output **[Windows only]**:

```
PS> Get-CimInstance Win32_OperatingSystem | Select-Object TotalVisibleMemorySize, FreePhysicalMemory

TotalVisibleMemorySize FreePhysicalMemory
---------------------- ------------------
              16777216            8388608
```

Both numbers are in KB: 16,777,216 KB total (16 GB), 8,388,608 KB free (8 GB). The number that matters is **free memory**, and whether it keeps falling. On Windows, Task Manager's "Available" is the same idea as Linux `free`'s "available" column — memory that is free *or* can be given up instantly. If available memory is near zero and the disk is thrashing, the machine is genuinely out of memory — see troubleshooting #2.

---

## 10. Network — can it reach anything, and is anything listening?

```powershell
Get-NetIPAddress -AddressFamily IPv4   # [Windows only] your IP addresses
Get-NetTCPConnection -State Listen     # [Windows only] listening TCP ports, and which process owns each
Get-NetTCPConnection -State Established   # [Windows only] current connections
Test-Connection -ComputerName 8.8.8.8 -Count 4   # can you reach the internet at all?
Test-Connection -ComputerName example.com -Count 4   # can you reach it *by name*? (tests DNS too)
Test-NetConnection -ComputerName example.com -Port 443   # [Windows only] can you reach that host *on that port*?
Resolve-DnsName example.com           # [Windows only] what IP does this name resolve to?
Invoke-WebRequest https://example.com -Method Head   # does a website answer? (headers only)
Invoke-WebRequest https://example.com | Select-Object -ExpandProperty Content | ForEach-Object { $_ -split "`n" } | Select-Object -First 5   # fetch a page, show the first lines
Invoke-RestMethod https://api.github.com/repos/UltronNisith/CloudDevs   # fetch JSON from an API, already parsed
```

Expected output **[Windows only]**:

```
PS> Get-NetTCPConnection -State Listen | Select-Object LocalAddress, LocalPort, OwningProcess | Format-Table -AutoSize

LocalAddress LocalPort OwningProcess
------------ --------- -------------
0.0.0.0      22                 890
0.0.0.0      5000              1234

PS> Test-NetConnection -ComputerName example.com -Port 443

ComputerName     : example.com
RemoteAddress    : 93.184.216.34
RemotePort       : 443
TcpTestSucceeded : True
```

How to read it: `0.0.0.0:5000` means "listening on all addresses, port 5000" — reachable from outside. `127.0.0.1:5000` means "localhost only" — reachable only from the same machine, which is why your app works with `Invoke-WebRequest http://localhost:5000` but not from your laptop. That one line explains half of all "it works on the machine but not from outside" mysteries. `TcpTestSucceeded : True` is the answer to "is the port open and answering?" — `False` means something is blocking it: the app is not listening, or the firewall is.

---

## 11. Users and who is logged in

```powershell
whoami                             # your username
Get-LocalUser                      # [Windows only] the local users on this machine
Get-LocalGroupMember Administrators   # [Windows only] who is an admin here?
New-LocalUser -Name "newuser" -Password (Read-Host -AsSecureString "Password")   # [careful] [Windows only] create a user
quser                              # [Windows only] who is logged in right now (the old command-line spelling)
```

---

## 12. Services and logs — the Windows service manager

```powershell
Get-Service                        # every service, and its state
Get-Service nginx                  # one service: name, status, start type
Get-Service | Where-Object Status -eq Running   # only the running ones
Start-Service nginx                # [careful] start it now
Stop-Service nginx                 # [careful] stop it now
Restart-Service nginx              # [careful] stop, then start
Set-Service nginx -StartupType Automatic   # [careful] start it automatically on every boot
Set-Service nginx -StartupType Disabled    # [careful] stop it starting on boot
Get-EventLog -LogName System -Newest 20    # [Windows only] the last 20 System log entries
Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 2; StartTime = (Get-Date).AddHours(-1) }   # [Windows only] errors in the last hour, from every service
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'nginx' } -MaxEvents 20   # [Windows only] one app's recent log entries
Get-Content C:\Logs\app.log -Tail 20 -Wait   # follow an app's own log file live
```

Expected output **[Windows only]**:

```
PS> Get-Service nginx

Status   Name               DisplayName
------   ----               -----------
Running  nginx              nginx Web Server

PS> Get-Service | Where-Object Status -eq Stopped | Select-Object -First 3

Status   Name               DisplayName
------   ----               -----------
Stopped  Spooler            Print Spooler
Stopped  Fax                Fax
```

The two things to read: `Status` (Running is good, Stopped means it is off, and a service that should be Running but is Stopped is the problem) and `StartType` (Automatic = starts on boot, Manual = starts only when asked, Disabled = cannot start). `Get-WinEvent` with a filter is the Windows twin of Linux `journalctl -u nginx --since "1 hour ago"` — it is how you find *why* a service failed.

---

## 13. Installing software — winget

```powershell
winget search nginx                # find a package by name
winget install Microsoft.PowerShell   # [careful] install PowerShell 7
winget install Git.Git             # [careful] install Git
winget upgrade --all               # [careful] update everything winget installed
winget list                        # what is installed
Install-Module -Name Pester -Scope CurrentUser   # [careful] install a PowerShell module (a library of cmdlets)
Update-Help                        # [careful] download the latest help text, so Get-Help works offline
```

`winget` is built into Windows 10/11 and is the closest thing Windows has to Linux `apt`. Chocolatey (`choco install git`) is the older community alternative — same idea, different spelling.

---

## 14. Handy combinations — the ones you will type daily

```powershell
Get-ChildItem; Get-Date             # run two commands, one after the other
Get-Service nginx -ErrorAction Stop  # stop on the first error instead of continuing
Get-ChildItem -Recurse | Out-File list.txt   # save output to a file (overwrites it)
Get-ChildItem -Recurse | Out-File list.txt -Append   # save output to a file (appends to it)
Get-Process | Export-Csv processes.csv -NoTypeInformation   # save a table as a spreadsheet
Import-Csv processes.csv | Where-Object CPU -gt 10   # read it back and filter it
Get-History                        # commands you have typed before
Invoke-History -Id 123             # [careful] re-run command number 123 from history
# Up arrow re-runs the last command; Ctrl+R searches history as you type (PSReadLine)
Clear-Host                         # clear the screen (cls works too, on Windows)
Get-Help Get-Process               # how does this cmdlet work?
Get-Help Get-Process -Examples     # show me examples, not theory
Get-Command *Service*              # find cmdlets with "Service" in the name
Get-Command -Verb Get -Noun *Process*   # find cmdlets by verb and noun
```

And the one to remember when a command is misbehaving: **Ctrl+C** stops it. **Ctrl+L** clears the screen. **Tab** completes a command or file name. And `-WhatIf` on any cmdlet that changes something shows you what *would* happen — use it before the real run, every time you are unsure.

### Aliases — the shortcuts (and one gotcha)

On Windows, PowerShell ships with short names for the common cmdlets, borrowed from Linux and from the old Windows command prompt:

| Alias | Real cmdlet |
| --- | --- |
| `ls`, `dir`, `gci` | `Get-ChildItem` |
| `cat`, `type`, `gc` | `Get-Content` |
| `ps`, `gps` | `Get-Process` |
| `cd`, `chdir` | `Set-Location` |
| `pwd`, `gl` | `Get-Location` |
| `rm`, `del` | `Remove-Item` |
| `cp`, `copy` | `Copy-Item` |
| `mv`, `move` | `Move-Item` |
| `cls` | `Clear-Host` |
| `man`, `help` | `Get-Help` |

**The gotcha, found while building this folder:** these aliases exist on *Windows* PowerShell. On PowerShell 7 running on Linux, `ls`, `cat` and `ps` are **not** aliases — `Get-Alias ls` fails with "cannot find a matching alias". So in scripts and notes, write the real cmdlet name (`Get-ChildItem`, not `ls`): it works everywhere, on every machine, in both versions.
