# Windows PowerShell — daily commands and troubleshooting saviors

The Windows half of the server skills in this repo. A lot of DevOps work happens on a Windows laptop talking to Linux servers — and sometimes the server itself *is* Windows. This folder is the PowerShell version of `../linux/`: the same ideas, the same plain English, the same "what you should see" outputs — in PowerShell's language.

## What is in this folder?

| File | What it is |
| --- | --- |
| `daily-commands.md` | The cheat sheet: the commands you will actually type every day, each with its expected output — so you can tell at a glance whether what you see is normal. |
| `troubleshooting.md` | The saviors: the ten problems that eat a beginner's afternoon, each as symptom → check → fix, with the healthy and broken outputs side by side. |
| `TESTING.md` + `scripts/test-on-windows.ps1` | Checks every read-only command in the cheat sheet on a real Windows machine (or any machine with PowerShell 7). Nothing destructive runs. |

## How to use it

1. **Read the cheat sheet once, top to bottom.** You will not remember every cmdlet — you will remember *which section* to look in.
2. **Keep it open in a second window** while you work. The Linux folder is its twin: section numbers match, so section 7 is disk in both, section 10 is network in both.
3. **When something breaks, go to `troubleshooting.md` first**, not to a search engine. The first check in each section takes under a minute and finds the cause most of the time.

## The three safety rules

Same as Linux, in PowerShell spelling:

1. **Read-only first.** `Get-ChildItem`, `Get-Content`, `Get-Process`, `Get-Service`, `Select-String` only look — they cannot break anything. Always look before you touch.
2. **Commands marked [careful] change or delete things** — `Remove-Item`, `Stop-Process`, `Set-ExecutionPolicy`, `Restart-Service`, `New-NetFirewallRule`. Read the line twice, check you are on the right machine (`hostname`), then run it. When a cmdlet offers `-WhatIf`, use it first: it shows what *would* happen without doing it.
3. **Never paste a command you do not understand**, from anywhere — not from a blog, not from a chat, not from this repo. If a line in here confuses you, the paragraph above it explains it.

## PowerShell 7 vs Windows PowerShell 5.1

Two versions exist, and they look almost identical:

- **Windows PowerShell 5.1** — built into every Windows 10/11 machine. Command: `powershell`. Some cmdlets in this folder (marked **[Windows only]**) exist only here.
- **PowerShell 7** — the modern, cross-platform version. Command: `pwsh`. Install it with `winget install Microsoft.PowerShell`. It runs on Windows, macOS and Linux, and almost everything in this folder works in it.

Unless a section says otherwise, the commands here work in both. Where they differ, the difference is named.

## What the expected outputs are

Outputs marked **[real run]** come from actually running the command — on PowerShell 7.4.6, in this repo's test machine. Outputs marked **[Windows only]** are typical Windows outputs: those cmdlets do not exist on Linux or macOS, so they were checked by reading Microsoft's documentation, not by running them here. Your numbers (disk size, memory, process names) will differ; the *shape* is what to compare against.

## Linux vs PowerShell — the translation table

| Linux | PowerShell | What it does |
| --- | --- | --- |
| `pwd` | `Get-Location` | Where am I? |
| `ls -l` | `Get-ChildItem` | List files |
| `cat file` | `Get-Content file` | Print a file |
| `grep "x" file` | `Select-String "x" file` | Find lines |
| `ps aux` | `Get-Process` | What is running? |
| `df -h` | `Get-PSDrive` / `Get-Volume` | Disk space |
| `free -h` | `Get-CimInstance Win32_OperatingSystem` | Memory |
| `tail -f log` | `Get-Content log -Tail 20 -Wait` | Follow a log live |
| `systemctl status x` | `Get-Service x` | Is the service running? |
| `curl url` | `Invoke-WebRequest url` | Fetch a web page |
| `ping host` | `Test-Connection host` | Can I reach it? |
| `ss -tlnp` | `Get-NetTCPConnection -State Listen` | What is listening? |
| `chmod +x file` | `Unblock-File file` / `Set-ExecutionPolicy` | Let it run |
| `kill 1234` | `Stop-Process -Id 1234` | Stop a process |
| `history` | `Get-History` | Commands you typed |
