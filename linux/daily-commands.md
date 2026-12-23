# Daily Linux commands — the cheat sheet

Every command has three things: **what it does in plain English**, the command itself, and **what you should see** — so you can tell normal from broken at a glance. Outputs are examples from a small test server; your numbers will differ, the shape will not.

A note on the prompt: `$` means "run as your normal user". `#` means "this needs root — use `sudo` in front of it". `[careful]` means the command changes or deletes something: read twice, then run.

---

## 1. Where am I, who am I, what is this machine?

```bash
pwd          # print working directory — which folder you are standing in
whoami       # your username
id           # your username, groups, and user id number
hostname     # this server's name
uname -a     # kernel + architecture (x86_64 or aarch64 — see ../arch/)
uptime       # how long the server has been up, and how busy it is
date         # current date and time on the server
cat /etc/os-release   # which Linux version this is
```

Expected output:

```
$ pwd
/home/saha

$ whoami
saha

$ id
uid=1000(saha) gid=1000(saha) groups=1000(saha),4(adm),27(sudo)

$ uptime
 23:45:01 up 22 min,  0 user,  load average: 0.30, 0.24, 0.20

$ cat /etc/os-release
PRETTY_NAME="Ubuntu 24.04.5 LTS"
NAME="Ubuntu"
VERSION_ID="24.04"
```

How to read `uptime`: the three load averages are the last 1, 5 and 15 minutes. On a 4-CPU server, anything under 4.00 is calm; over 4.00 for a while means the server is queuing work. `up 22 min` tells you the server restarted recently — worth knowing if a service is missing.

---

## 2. Moving around and looking at files

```bash
ls              # list this folder (names only)
ls -l           # long list: permissions, owner, size, date
ls -lh          # same, with human sizes (K, M, G instead of bytes)
ls -la          # long list including hidden files (names starting with .)
ls -lt          # newest first — find the file that just changed
cd /var/log     # go to a folder (absolute path, from the root)
cd ..           # go up one folder
cd ~            # go home
cd -            # go back to the folder you were just in
file app.py     # what kind of file is this?
find . -name "*.log"        # find files by name, under this folder
find /var/log -name "*.log" -mtime -1   # log files changed in the last day
```

Expected output:

```
$ ls -lh
total 24K
drwxr-xr-x 2 saha saha 4.0K Dec 23 09:27 clouddevs
-rw-rw-r-- 1 saha saha  12K Dec 23 08:17 notes.txt

$ file notes.txt
notes.txt: ASCII text
```

How to read `ls -l`: the first column is permissions (`drwxr-xr-x` = directory, `rwx` for the owner, `r-x` for the group, `r-x` for everyone else). The third and fourth columns are owner and group. The fifth is size. If a file you need to run has no `x`, that is your problem — see section 6.

---

## 3. Reading files

```bash
cat file.txt            # print the whole file
less file.txt           # read a long file page by page (q to quit, / to search)
head -20 file.txt       # first 20 lines
tail -20 file.txt       # last 20 lines
tail -f app.log         # follow a log live — new lines appear as they are written (Ctrl+C to stop)
wc -l file.txt          # how many lines
grep "error" app.log    # lines containing "error"
grep -i "error" app.log # same, ignoring case (Error, ERROR, error)
grep -r "TODO" .        # search every file under this folder
grep -c "error" app.log # how many matching lines, just the number
```

Expected output:

```
$ tail -20 app.log
2026-12-23 09:27:10 INFO server started on port 5000
2026-12-23 09:27:11 INFO ready to serve requests

$ grep -i "error" app.log
2026-12-23 09:30:02 ERROR failed to connect to database: connection refused

$ wc -l app.log
1240 app.log
```

`tail -f` is the single most-used troubleshooting command there is: start it in one window, reproduce the problem in another, and watch the error appear live.

---

## 4. Text power tools — pipes and filters

The pipe `|` sends one command's output into the next. Almost every "clever" Linux one-liner is just a chain of these:

```bash
ps aux | grep python        # processes, filtered to python ones
ps aux | grep -v grep       # same, without the grep command itself showing up
df -h | grep -v tmpfs       # disk usage, hiding the noise rows
history | tail -20          # your last 20 commands
cat app.log | sort | uniq -c | sort -nr | head   # the most common lines, counted
awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -5   # top 5 IP addresses in a web log
cut -d: -f1 /etc/passwd     # first field of every line, fields split by :
sed 's/old/new/' file.txt   # replace the first "old" with "new" on each line
```

Expected output:

```
$ ps aux | grep python
saha  1234  0.1  0.5  15200  4200 ?  Sl  09:27  0:01 python3 app.py

$ awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -3
    142 203.0.113.10
     87 198.51.100.23
     31 192.0.2.44
```

The `sort | uniq -c | sort -nr | head` chain is worth memorising: it turns any list into a ranked top-10. It works on log lines, IP addresses, error messages — anything.

---

## 5. Files and folders — creating, copying, moving, deleting

```bash
mkdir -p projects/demo     # make folders (the -p makes parents too, and does not complain if it exists)
touch notes.txt            # create an empty file (or update an existing file's timestamp)
cp app.py app.py.bak       # copy a file
cp -r folder/ backup/      # copy a folder and everything in it
mv old.txt new.txt         # rename, or move to another folder
rm file.txt                # [careful] delete a file — no recycle bin, no undo
rm -r folder/              # [careful] delete a folder and everything in it
rm -i file.txt             # delete, asking first — the safe version
ln -s /opt/app/current app # a shortcut (symlink) pointing at another path
tar -czf backup.tar.gz folder/   # pack a folder into one compressed file
tar -xzf backup.tar.gz           # unpack it
```

There is no undo for `rm`. The two habits that save people: `rm -i` when you are unsure, and `mv file.txt /tmp/` instead of `rm` when you want it gone but might change your mind — `/tmp` is cleaned automatically.

---

## 6. Permissions — who can do what

```bash
ls -l app.py                       # see the permissions
chmod +x script.sh                 # [careful] make a file executable
chmod 644 file.txt                 # [careful] owner read+write, everyone else read-only
chmod 600 ~/.ssh/id_rsa            # [careful] private key: only you may read it (SSH demands this)
chmod 755 folder/                  # [careful] folder: everyone may enter and list, only you may write
chown saha:saha file.txt           # [careful] change owner (needs sudo)
sudo command                       # run one command as root
sudo -i                            # [careful] become root for a while (type exit to leave)
```

How to read `-rw-r--r--`: the first `-` is "a file" (`d` would be a directory, `l` a link). Then three groups of three: `rw-` (owner: read, write), `r--` (group: read only), `r--` (everyone else: read only). The numbers are the same thing in short: 4 = read, 2 = write, 1 = execute; 6 = 4+2, 7 = 4+2+1. So `644` is `rw-r--r--` and `755` is `rwxr-xr-x`.

The two permission errors you will meet most:

```
$ ./script.sh
-bash: ./script.sh: Permission denied        # fix: chmod +x script.sh

$ cat /etc/shadow
cat: /etc/shadow: Permission denied          # fix: sudo cat /etc/shadow
```

---

## 7. Disk — is there space, and what is eating it?

```bash
df -h              # disk space, human sizes, all mounted filesystems
df -h /            # just the root filesystem
df -i              # inodes — the count of files, not their size (see troubleshooting #9)
du -sh folder/     # how big is this folder, total
du -h --max-depth=1 /var | sort -hr | head -10   # the 10 biggest things under /var
lsblk              # the disks themselves, and their partitions
mount | column -t  # what is mounted where
```

Expected output:

```
$ df -h
Filesystem      Size  Used Avail Use% Mounted on
overlay         7.5G   56M  7.5G   1% /

$ du -sh ~/workspace/clouddevs
892K    /home/hatch/workspace/clouddevs

$ lsblk
NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
vda    253:0    0  7.7G  1 disk
vdc    253:32   0  150G  0 disk
`-vdc1 253:33   0  150G  0 part
```

The column to watch in `df -h` is `Use%`. Under 80% is calm, 80–90% is "clean up soon", over 90% is "do it today", 100% is "things are already breaking".

---

## 8. Processes — what is running, and how to stop it

```bash
ps aux                    # every process: user, PID, CPU, memory, command
ps aux --sort=-%cpu | head -10    # the 10 hungriest processes by CPU
ps aux --sort=-%mem | head -10    # the 10 hungriest by memory
top                       # live view — press q to quit, M sorts by memory, P by CPU
top -b -n 1 | head -15    # one snapshot of top, printed once (for scripts and notes)
pgrep -a python           # find processes by name, with their commands
kill 1234                 # [careful] ask process 1234 to stop politely
kill -9 1234              # [careful] force-kill it — only when the polite one did not work
pkill -f "app.py"         # [careful] kill by name pattern
jobs                      # background jobs in this shell
```

Expected output:

```
$ ps aux --sort=-%cpu | head -4
USER   PID %CPU %MEM    VSZ   RSS TTY  STAT START   TIME COMMAND
root   706  3.8  4.7 1983052 386220 ?   Sl   23:22   0:51 /opt/hatch/bin/hatch daemon
root     1  0.0  0.1  21096 12224 ?     Ss   23:22   0:00 /usr/lib/systemd/systemd

$ top -b -n 1 | head -8
top - 23:45:02 up 22 min,  0 user,  load average: 0.30, 0.24, 0.20
Tasks:   7 total,   1 running,   6 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  2.4 sy,  0.0 ni, 97.6 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   7997.8 total,    191.2 free,   7715.7 used,    532.8 buff/cache
```

How to read `top`: `%Cpu(s)` — `id` is idle, so 97.6 id means the machine is 97.6% idle (calm). `wa` is waiting on disk; high `wa` with slow everything means the disk is the bottleneck, not the CPU. In `ps`, `STAT` `S` is sleeping (normal), `R` is running, `Z` is a zombie — a dead process its parent has not cleaned up; a few are harmless, many mean a bug.

---

## 9. Memory and CPU

```bash
free -h            # memory: total, used, free, available
free -h -s 2       # same, refreshing every 2 seconds (Ctrl+C to stop)
vmstat 1 3         # CPU, memory, disk and swap, 3 samples one second apart
nproc              # how many CPUs
lscpu | head -20   # CPU model and details
```

Expected output:

```
$ free -h
               total        used        free      shared  buff/cache   available
Mem:           7.8Gi       7.6Gi       173Mi       168Mi       529Mi       261Mi
Swap:          1.0Gi       144Mi       879Mi
```

The column that matters is **available**, not **free**. Linux uses spare memory as cache (`buff/cache`), so `free` can look tiny on a healthy machine. If `available` is near zero *and* `Swap used` keeps growing, the machine is genuinely out of memory — see troubleshooting #2.

---

## 10. Network — can it reach anything, and is anything listening?

```bash
ip -brief address       # your IP addresses, one line each
ip route                # how traffic leaves this machine (the default gateway)
ss -tlnp                # listening TCP ports, and which process owns each (needs sudo for all processes)
ss -tulpn               # listening TCP and UDP ports
ss -tn state established # current connections
ping -c 4 8.8.8.8       # can you reach the internet at all?
ping -c 4 example.com   # can you reach it *by name*? (tests DNS too)
curl -I https://example.com   # does a website answer? (-I asks for headers only)
curl -s https://example.com | head -5   # fetch a page quietly, show the first lines
dig example.com +short  # what IP does this name resolve to?
nslookup example.com    # same, older tool
hostname -I             # just your IP addresses
```

Expected output:

```
$ ip -brief address
lo               UNKNOWN        127.0.0.1/8 ::1/128
eth0             UP             198.51.100.23/24

$ ss -tlnp
State Recv-Q Send-Q Local Address:Port Peer Address:Port Process
LISTEN 0      4096   0.0.0.0:22          0.0.0.0:*          users:(("sshd",pid=890,fd=3))
LISTEN 0      4096   0.0.0.0:5000        0.0.0.0:*          users:(("python3",pid=1234,fd=3))

$ ping -c 4 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=118 time=12.4 ms
--- 8.8.8.8 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss
```

How to read `ss -tlnp`: `0.0.0.0:5000` means "listening on all addresses, port 5000" — reachable from outside. `127.0.0.1:5000` means "localhost only" — reachable only from the same machine, which is why your app works with `curl localhost:5000` but not from your laptop. That one line explains half of all "it works on the server but not from outside" mysteries.

---

## 11. Users and who is logged in

```bash
who        # who is logged in right now
w          # who is logged in, and what they are doing
last -20   # the last 20 logins (and reboots)
sudo adduser newname      # [careful] create a user (Ubuntu/Debian)
sudo useradd -m -s /bin/bash newname   # [careful] create a user (RHEL)
sudo passwd username      # [careful] set or change a password
```

---

## 12. Services and logs — systemd

```bash
systemctl status nginx            # is it running? since when? any recent errors?
systemctl start nginx             # [careful] start it now
systemctl stop nginx              # [careful] stop it now
systemctl restart nginx           # [careful] stop, then start
systemctl enable nginx            # [careful] start it automatically on every boot
systemctl disable nginx           # [careful] stop it starting on boot
systemctl is-enabled nginx        # will it start on boot? (enabled / disabled)
journalctl -u nginx               # this service's logs
journalctl -u nginx -f            # follow them live
journalctl -u nginx --since "1 hour ago"   # the last hour only
journalctl -p err --since today   # all errors today, from every service
```

Expected output:

```
$ systemctl status nginx
● nginx.service - A high performance web server
     Loaded: loaded (/usr/lib/systemd/system/nginx.service; enabled)
     Active: active (running) since Mon 2026-12-23 09:27:10 UTC; 14h ago
   Main PID: 1234 (nginx)
      Tasks: 3
     Memory: 5.2M
```

The two lines to read: `Loaded: ...; enabled` (starts on boot — good) and `Active: active (running)` (running now — good). `Active: failed` or `inactive (dead)` is the broken state; `journalctl -u nginx` then shows why.

---

## 13. Installing software — apt (Ubuntu/Debian)

```bash
sudo apt update              # [careful] refresh the list of available packages
sudo apt upgrade             # [careful] install updates for everything installed
sudo apt install curl        # [careful] install one package
sudo apt search nginx        # find a package by name
sudo apt remove nginx        # [careful] uninstall, keeping its config files
sudo apt autoremove          # [careful] remove packages nothing needs any more
```

On RHEL 8/9 the equivalents are `sudo dnf check-update`, `sudo dnf update`, `sudo dnf install curl`, `sudo dnf search nginx`, `sudo dnf remove nginx`. Same ideas, different spelling.

---

## 14. Handy combinations — the ones you will type daily

```bash
command1 && command2        # run command2 only if command1 worked
command1 || command2        # run command2 only if command1 failed
cmd > file.txt              # save output to a file (overwrites it)
cmd >> file.txt             # save output to a file (appends to it)
cmd 2> errors.txt           # save only the errors
cmd > out.txt 2>&1          # save output and errors together
history                     # commands you have typed before
!123                        # [careful] re-run command number 123 from history
Ctrl+R                      # search your history as you type
watch -n 2 "df -h"          # re-run a command every 2 seconds (Ctrl+C to stop)
clear                       # clear the screen
```

And the one to remember when a command is misbehaving: **Ctrl+C** stops it. **Ctrl+D** logs out (or closes the input). **Ctrl+L** clears the screen.
