# Testing the Linux cheat sheet on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash linux/scripts/test-on-linux-server.sh
```

## What it checks

1. **The commands exist** — every tool the cheat sheet relies on (`pwd`, `ls`, `grep`, `ps`, `top`, `df`, `du`, `free`, `vmstat`, `ss`, `ip`, `ping`, `curl`, `dig`, `systemctl`, `journalctl`, `tar`, `find`, `awk`, `sed`, `lsof`, `lsblk`) is actually installed.
2. **The read-only commands run** — each one exits successfully and produces output in the shape the cheat sheet shows: `df -h` has a `Use%` column, `free -h` has a `Mem:` line, `ps aux` has a `PID` header, `ss -tlnp` runs, `ip -brief address` lists an interface, `uptime` shows load averages, `ls -l` shows permissions.
3. **The troubleshooting checks work** — `df -i` (inodes), `lsof` (open files, including deleted ones), `systemctl status` and `journalctl` run without error, so the saviors in `troubleshooting.md` are usable on this machine.
4. **The docs match the tools** — every command name the cheat sheet teaches in its read-only sections is present on the machine.

## What it needs

- A Linux server (checked on Ubuntu 24.04). Nothing else to install: every command it runs is part of a normal server install.
- No `sudo` for the read-only checks. The `systemctl status` and `journalctl` checks run as the current user and may show less without root — that is fine, they still run.

## What it does not do

- It does not install software, change files, stop services, or delete anything. Every command it runs is read-only.
- It does not test the `[careful]` commands (`rm`, `kill`, `chmod`, `ufw allow`, `apt upgrade`) — those change the machine, so they are documented, not executed. The cheat sheet says so next to each one.

## Status

The cheat sheet commands were run end-to-end in Teddy's VM on Ubuntu 24.04 — the expected outputs in `daily-commands.md` are real outputs from that run, trimmed to the useful lines. One exception: `ping` cannot open a raw socket in that VM ("Operation not permitted"), so the test script accepts that as a skip there; on a normal server `ping` answers as shown. The full test on Saha's Linux server still waits for his server access — the script is ready and waiting for it.
