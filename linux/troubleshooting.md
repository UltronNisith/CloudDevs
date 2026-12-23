# Troubleshooting saviors — when the server says no

Each problem follows the same shape: **what you see**, the **first check** (under a minute, finds the cause most of the time), then the **fix**. The expected outputs show the healthy state and the broken state side by side, so you know which one you are looking at.

## The first 60 seconds — the triage that fits every problem

Before diving into any section below, run these four. They answer the four questions that rule out half of all problems: is the machine up, is the disk full, is it out of memory, is the service running?

```bash
uptime; df -h /; free -h; systemctl status <service-name> --no-pager | head -5
```

If all four look healthy, the problem is almost never the server — it is the app, the config, or the network. That alone saves an hour of looking in the wrong place.

---

## 1. "No space left on device" — the disk is full

**What you see:** writes fail, apps crash, logs stop, `apt` and `docker` refuse to work, and the error says `No space left on device`.

**First check:**

```bash
df -h /
```

Broken:

```
Filesystem      Size  Used Avail Use% Mounted on
overlay         7.5G  7.5G     0 100% /
```

Healthy is anything under 90% in the `Use%` column.

**Find what ate it:**

```bash
sudo du -h --max-depth=1 /var 2>/dev/null | sort -hr | head -10
sudo du -sh /var/log /tmp /home/* 2>/dev/null
```

Usual culprits, in order: `/var/log` (a service logging errors in a loop), `/var/lib/docker` (old images and containers), `/tmp` (forgotten downloads), a runaway app writing a giant file somewhere in `/home`.

**Fix:**

```bash
sudo journalctl --vacuum-size=200M     # [careful] trim system logs to 200 MB
sudo apt clean                          # [careful] delete downloaded package files
docker system prune -a                  # [careful] only if Docker is the culprit — deletes unused images
# then delete the actual culprit file, once you know which one it is:
sudo rm /var/log/huge-old.log          # [careful]
```

Never delete a file just because it is big — check what it is first (`ls -lh`, `tail` it). Deleting a database file or a live log a running process is writing to makes things worse, not better.

---

## 2. The server is slow or unresponsive — high CPU or out of memory

**What you see:** commands take seconds, SSH is sluggish, the load average in `uptime` is far above the CPU count.

**First check:**

```bash
uptime
top -b -n 1 | head -15
free -h
```

Broken (CPU):

```
 23:45:01 up 3 days,  0 user,  load average: 8.40, 7.90, 6.20
%Cpu(s):  92.0 us,  3.0 sy,  0.0 ni,  5.0 id,  0.0 wa
    PID USER  %CPU %MEM  TIME+ COMMAND
   4567 saha  380.0  1.2  12:34.56 python3 runaway.py
```

On a 4-CPU server, a load of 8.40 means twice as much work as the CPUs can do. One process at 380% CPU is using almost 4 cores by itself — that is the culprit, and `top` names it.

Broken (memory):

```
Mem:           7.8Gi       7.6Gi       120Mi       168Mi       400Mi       40Mi
Swap:          1.0Gi       980Mi        44Mi
```

`available` at 40 Mi and swap nearly full: genuinely out of memory, not just cache (see cheat sheet section 9).

**Fix:**

```bash
kill 4567                 # [careful] ask the runaway process to stop
kill -9 4567              # [careful] force it, only if the polite kill did not work
sudo dmesg | grep -i "out of memory" | tail -5    # did the kernel kill something already?
sudo journalctl -p err --since "1 hour ago"      # what was failing while it was slow?
```

Then fix the cause, not just the symptom: a loop in the code, a job that should run once an hour running once a minute, or a server that simply needs more memory. Killing the process buys time; it does not fix the reason it ran away.

---

## 3. A service will not start

**What you see:** `systemctl start nginx` returns an error, or the service shows `failed`.

**First check:**

```bash
sudo systemctl status nginx --no-pager
sudo journalctl -u nginx --since "10 minutes ago" --no-pager | tail -20
```

Broken:

```
● nginx.service - A high performance web server
     Loaded: loaded (/usr/lib/systemd/system/nginx.service; enabled)
     Active: failed (Result: exit-code) since Mon 2026-12-23 09:30:02 UTC
   Main PID: 1234 (code=exited, status=1/FAILURE)
Dec 23 09:30:02 host nginx[1234]: nginx: [emerg] bind() to 0.0.0.0:80 failed (98: Address already in use)
```

The last two lines are the answer: something else is already using port 80. That is the most common "service will not start" cause — a config error is second, and the log names the exact line.

**Fix:**

```bash
sudo ss -tlnp | grep :80        # who owns port 80?
sudo systemctl stop apache2     # [careful] stop the other service, if that is what it is
sudo nginx -t                   # test the config before starting — it names the bad line
sudo systemctl start nginx      # [careful] try again
```

The habit to keep: always run the config test (`nginx -t`, `apachectl configtest`, `sshd -t`) *before* restarting a service. A restart with a broken config takes a working service down.

---

## 4. "Connection refused" — nothing is listening on that port

**What you see:** `curl` or your browser says `Connection refused`, but the server itself is up.

**First check:**

```bash
sudo ss -tlnp | grep :5000
curl -v http://localhost:5000/ 2>&1 | head -10
```

Broken:

```
$ sudo ss -tlnp | grep :5000
$ curl -v http://localhost:5000/
* connect to 127.0.0.1 port 5000 failed: Connection refused
```

Empty output from `ss` means nothing is listening on 5000 at all. The app is not running — this is not a firewall problem. (If `ss` *did* show the port, the problem is the firewall or the bind address; see #5.)

**Fix:**

```bash
sudo systemctl status myapp --no-pager    # is it supposed to be running?
sudo journalctl -u myapp --since "10 minutes ago" --no-pager | tail -20   # why did it stop?
sudo systemctl start myapp                # [careful] start it
sudo ss -tlnp | grep :5000                # confirm it is listening now
```

---

## 5. It works on the server but not from outside — firewall or bind address

**What you see:** `curl localhost:5000` on the server works. From your laptop, the same address times out or is refused.

**First check:**

```bash
sudo ss -tlnp | grep :5000
sudo ufw status            # Ubuntu firewall (or: sudo firewall-cmd --list-all   on RHEL)
```

Broken (bind address):

```
LISTEN 0  4096  127.0.0.1:5000  0.0.0.0:*  users:(("python3",pid=1234,fd=3))
```

`127.0.0.1:5000` means "localhost only" — the app never offered itself to the outside world. Compare with healthy:

```
LISTEN 0  4096  0.0.0.0:5000    0.0.0.0:*  users:(("python3",pid=1234,fd=3))
```

Broken (firewall):

```
$ sudo ufw status
Status: active
To                         Action      From
--                         ------      ----
22/tcp                     ALLOW       Anywhere
```

Port 5000 is not in the list, so the firewall drops it even though the app is listening.

**Fix:**

```bash
# Bind address: start the app on all interfaces (app-specific — for example):
#   python3 app.py --host 0.0.0.0
#   or set the bind address in its config to 0.0.0.0
# Firewall: allow the port (Ubuntu):
sudo ufw allow 5000/tcp     # [careful] opens the port to the world — prefer your IP if you can
# Firewall: allow the port (RHEL):
sudo firewall-cmd --permanent --add-port=5000/tcp && sudo firewall-cmd --reload   # [careful]
```

---

## 6. "Permission denied"

**What you see:** a file or folder refuses you, or a script will not run.

**First check:**

```bash
ls -l the-file
id
```

Broken:

```
$ ls -l deploy.sh
-rw-r--r-- 1 saha saha  245 Dec 23 09:27 deploy.sh
$ ./deploy.sh
-bash: ./deploy.sh: Permission denied
```

No `x` in the permissions: the file is not executable. And:

```
$ cat /etc/shadow
cat: /etc/shadow: Permission denied
```

That file belongs to root and is not readable by anyone else — correct behaviour, not a bug.

**Fix:**

```bash
chmod +x deploy.sh              # [careful] make it executable
sudo cat /etc/shadow            # read a root-owned file with sudo, when you genuinely need to
ls -ld /var/www                 # is it the folder, not the file? (missing x on a folder blocks entering it)
sudo chown -R saha:saha /path   # [careful] only when the files should actually be yours
```

Never fix a permission problem with `chmod 777`. It works, and it leaves the file readable, writable and executable by everyone on the machine — including anything that breaks in later. Find the right owner and the right permission instead.

---

## 7. SSH says "Connection refused" or "Permission denied (publickey)"

**What you see:** you cannot log in at all.

**First check (from the server console, or another way in):**

```bash
sudo systemctl status ssh --no-pager | head -5
sudo ss -tlnp | grep :22
ls -l ~/.ssh/authorized_keys
```

Broken — SSH not running:

```
$ sudo ss -tlnp | grep :22
$ sudo systemctl status ssh
     Active: inactive (dead)
```

Broken — key permissions (SSH refuses keys that are too open):

```
$ ls -l ~/.ssh/
-rw-rw-r-- 1 saha saha  392 Dec 23 09:27 authorized_keys
-rw-rw-rw- 1 saha saha  2602 Dec 23 09:27 id_rsa
```

`id_rsa` must be `600` (only you can read it); `authorized_keys` must be `600` and `~/.ssh` must be `700`. SSH checks this and silently refuses the key if it is wrong — it does not tell you why in the login error.

**Fix:**

```bash
sudo systemctl start ssh && sudo systemctl enable ssh    # [careful]
chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys ~/.ssh/id_rsa   # [careful]
ssh -v user@host    # from your laptop: -v shows which key was tried and why it failed
```

---

## 8. DNS fails — names do not resolve, but IPs work

**What you see:** `ping 8.8.8.8` works, `ping google.com` says `Name or service not known`. The internet is fine; name lookup is broken.

**First check:**

```bash
ping -c 2 8.8.8.8
ping -c 2 google.com
cat /etc/resolv.conf
dig google.com +short
```

Broken:

```
$ ping -c 2 8.8.8.8
2 packets transmitted, 2 received, 0% packet loss
$ ping -c 2 google.com
ping: google.com: Name or service not known
$ cat /etc/resolv.conf
nameserver 10.0.0.2
$ dig google.com +short
;; connection timed out; no servers could be reached
```

The nameserver `10.0.0.2` does not answer — it may be a dead company DNS server, or a leftover from an old network.

**Fix:**

```bash
# Try a public DNS server directly, to confirm the diagnosis:
dig @8.8.8.8 google.com +short     # if this answers, the server's DNS config is the problem
# Then fix /etc/resolv.conf (or the network config that generates it):
#   nameserver 8.8.8.8
#   nameserver 1.1.1.1
# On a cloud server, fix it in the network config (netplan / NetworkManager),
# not by editing resolv.conf by hand — it gets overwritten on reboot.
```

---

## 9. "No space left" — but `df` says there is space

**What you see:** `No space left on device`, yet `df -h` shows gigabytes free.

**First check:**

```bash
df -h /
df -i /
```

Broken:

```
$ df -h /
Filesystem      Size  Used Avail Use% Mounted on
overlay         7.5G  3.0G  4.5G  40% /
$ df -i /
Filesystem     Inodes IUsed  IFree IUse% Mounted on
overlay        524288 524288      0 100% /
```

The disk is 40% full but the **inodes are 100% used**: the filesystem has run out of *file slots*, not bytes. A million tiny files — a runaway log rotation, a cache directory, a mail queue — does this.

**Fix:**

```bash
# Find the folder with the most files:
sudo find /var -xdev -type f | cut -d/ -f1-3 | sort | uniq -c | sort -nr | head -5
sudo find /var/spool -type f | wc -l
# Delete the pile of tiny files once you know which folder it is:
sudo find /var/cache/app -type f -mtime +30 -delete    # [careful] older than 30 days, in that folder only
```

---

## 10. Deleted a file, but the disk did not free up

**What you see:** you deleted a huge log file, `df -h` still shows the disk full.

**First check:**

```bash
sudo lsof | grep deleted
```

Broken:

```
nginx   1234  root  3w   REG  253,0  5242880000  123456 /var/log/nginx/access.log (deleted)
```

The file is deleted from the directory, but nginx still has it open — and Linux only frees the space when the *last* process holding it closes it. The 5 GB is still sitting there, invisible to `ls`.

**Fix:**

```bash
sudo systemctl restart nginx    # [careful] the process closes the file, the space comes back
# Better, next time: empty the file instead of deleting it, while the process runs:
: > /var/log/nginx/access.log   # [careful] truncates the file to zero bytes, same inode, no restart needed
```

The `: > file` trick is the one to remember: it empties a live log without disturbing the process writing to it.

---

## The mindset, in one paragraph

Almost every server problem is one of five things: no disk, no memory, not running, not listening, or no permission. The triage at the top of this file tells you which one in a minute. The sections above then tell you exactly where to look next — and the expected outputs tell you when you have found it, because the broken output looks different from the healthy one, and now you know what both look like.
