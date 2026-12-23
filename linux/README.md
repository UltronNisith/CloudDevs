# Linux — daily commands and troubleshooting saviors

The folder every other folder in this repo quietly depends on. Docker, Kubernetes, Ansible, Terraform and CloudFormation all run *on* a Linux server — and when something goes wrong, the fix is usually a Linux command, not a tool command.

## What is in this folder?

| File | What it is |
| --- | --- |
| `daily-commands.md` | The cheat sheet: the commands you will actually type every day, each with its expected output — so you can tell at a glance whether what you see is normal. |
| `troubleshooting.md` | The saviors: the ten problems that eat a beginner's afternoon, each as symptom → check → fix, with the healthy and broken outputs side by side. |
| `TESTING.md` + `scripts/test-on-linux-server.sh` | Checks every read-only command in the cheat sheet on a real server. Nothing destructive runs. |

## How to use it

1. **Read the cheat sheet once, top to bottom.** You will not remember every command — you will remember *which section* to look in.
2. **Keep it open in a second window** while you work through the other folders. Every Docker or Ansible lab that says "run this on the server" assumes the commands in section 1.
3. **When something breaks, go to `troubleshooting.md` first**, not to a search engine. The first check in each section takes under a minute and finds the cause most of the time.

## The three safety rules

1. **Read-only first.** `ls`, `cat`, `ps`, `df`, `ss`, `grep` only look — they cannot break anything. Always look before you touch.
2. **Commands marked [careful] change or delete things** — `rm`, `kill`, `chmod`, `chown`, `systemctl restart`, `apt upgrade`. Read the line twice, check you are in the right folder (`pwd`) and the right server (`hostname`), then run it.
3. **Never paste a command you do not understand**, from anywhere — not from a blog, not from a chat, not from this repo. If a line in here confuses you, the paragraph above it explains it. That is the whole point of the plain-English notes.

## What this assumes

- An Ubuntu/Debian server (the commands were checked on Ubuntu 24.04). RHEL differences are noted where they matter (`dnf` instead of `apt`, `firewalld` instead of `ufw`).
- You are logged in as a normal user with `sudo`. The examples show a normal prompt (`$`); a few system commands need `sudo` and say so.
- The expected outputs in these files are **examples** — real outputs from a small test server, trimmed to the useful lines. Your numbers (disk size, memory, process names) will differ; the *shape* is what to compare against.
