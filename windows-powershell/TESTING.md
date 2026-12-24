# Testing the PowerShell cheat sheet on a real Windows machine

The test script is at `scripts/test-on-windows.ps1`.
Run it from the CloudDevs repo root:

```powershell
pwsh -File windows-powershell/scripts/test-on-windows.ps1
```

(On Windows PowerShell 5.1, `powershell -File windows-powershell\scripts\test-on-windows.ps1` works the same way.)

## What it checks

1. **The commands exist** — every cmdlet the cheat sheet relies on (`Get-Location`, `Get-ChildItem`, `Get-Content`, `Select-String`, `Get-Process`, `Get-PSDrive`, `Test-Connection`, `Invoke-WebRequest`, `Get-Help`, `Get-Command`, `Get-History`, and the Windows-only ones) is actually available.
2. **The read-only commands run** — each one completes and produces output in the shape the cheat sheet shows: `Get-PSDrive` lists a drive, `Get-Process` lists processes, `Get-ChildItem` finds the cheat sheet itself, `Select-String` finds a section in it, `Get-Date -Format` prints a short date.
3. **The Windows-only checks run — on Windows** — `Get-Service`, `Get-NetTCPConnection`, `Test-NetConnection`, `Resolve-DnsName`, `Get-Volume`, `Get-WinEvent`, `Get-LocalUser` and `Get-Acl` are checked only when the machine is Windows. On PowerShell 7 running on Linux or macOS they are **skipped, not failed**: those cmdlets do not exist there, and the cheat sheet says so next to each one.
4. **The docs match the tools** — every core cmdlet the test checks is taught in `daily-commands.md`, and `troubleshooting.md` has the triage and the disk-full savior.

## What it needs

- A Windows machine with PowerShell (5.1 or 7), or any machine with PowerShell 7 for the cross-platform checks.
- No administrator rights for the read-only checks. `Get-Service` and `Get-WinEvent` show less without admin — that is fine, they still run.

## What it does not do

- It does not install software, change files, stop services, or delete anything. Every command it runs is read-only.
- It does not test the `[careful]` commands (`Remove-Item`, `Stop-Process`, `Set-ExecutionPolicy`, `New-NetFirewallRule`, `Restart-Service`) — those change the machine, so they are documented, not executed. The cheat sheet says so next to each one.

## Status

The cheat sheet commands were run end-to-end in Teddy's VM with PowerShell 7.4.6 on Ubuntu 24.04 — the outputs marked **[real run]** in `daily-commands.md` come from that run. Two honest limits from that run: `Test-Connection` to localhost timed out there (raw sockets are blocked in that VM, the same limit the Linux test hit with `ping`), and the Windows-only cmdlets are absent on Linux by design, so they are skipped there and marked **[Windows only]** in the docs. The full test on a real Windows machine still waits for Saha's Windows access — the script is ready and waiting for it.
