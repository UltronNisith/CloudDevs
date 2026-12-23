#!/usr/bin/env bash
# Test the Linux cheat sheet on a real Linux server.
# Run from the CloudDevs repo root:  bash linux/scripts/test-on-linux-server.sh
# Safe by design: every command here is read-only. It never installs,
# deletes, stops or changes anything. The [careful] commands in the
# cheat sheet are documented, not executed.
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-linux-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-linux-test.log)"; fi
}
check_out() { # check_out "name" "pattern" command...
  local name="$1" pattern="$2"; shift 2
  if "$@" 2>/dev/null | grep -q "$pattern"; then ok "$name"; else bad "$name (no '$pattern' in output)"; fi
}

echo "== CloudDevs Linux cheat sheet — Linux server test =="
echo "Repo: $PWD"
echo

# --- The tools exist ---
echo "-- Commands exist --"
for c in pwd whoami id hostname uname uptime date ls cd file find cat less head tail wc grep sort uniq awk sed cut cp mv mkdir touch ln tar chmod chown df du lsblk mount ps top pgrep free vmstat nproc lscpu ss ip ping curl dig nslookup who w last systemctl journalctl apt history watch clear; do
  check "command exists: $c" command -v "$c"
done
echo

# --- Read-only commands run and look the way the cheat sheet shows ---
echo "-- Daily commands --"
check_out "pwd prints a folder" "^/" pwd
check_out "whoami prints a name" "." whoami
check_out "uname -a mentions Linux" "Linux" uname -a
check_out "uptime shows load average" "load average" uptime
check_out "os-release names the distro" "NAME=" cat /etc/os-release
check_out "ls -l shows permissions" "^-" ls -l linux/README.md
check_out "find finds the cheat sheet" "daily-commands" find linux -name "daily-commands.md"
check_out "wc counts lines" "linux/daily-commands.md" wc -l linux/daily-commands.md
check_out "grep finds a section" "Processes" grep "Processes" linux/daily-commands.md
check_out "df -h has a Use% column" "Use%" df -h
check_out "df -i has an IUse% column" "IUse%" df -i
check_out "du measures a folder" "linux" du -sh linux
check_out "lsblk lists a disk" "disk" lsblk
check_out "ps aux has a PID header" "PID" ps aux
check_out "ps sorted by CPU runs" "PID" ps aux --sort=-%cpu
check_out "top snapshot shows Cpu" "%Cpu" top -b -n 1
check_out "pgrep finds a process" "bash" pgrep -a bash
check_out "free -h has a Mem line" "^Mem:" free -h
check_out "vmstat prints a sample" "procs" vmstat 1 2
check_out "nproc prints a number" "^[0-9]" nproc
check_out "ss lists listening ports (or runs cleanly)" "State" ss -tlnp
check_out "ip lists an interface" "lo" ip -brief address
# ping needs a raw socket: in a restricted sandbox it is refused with
# "Operation not permitted" — that is the sandbox, not the cheat sheet.
# On a normal server it answers. Pass either way, and say which it was.
if ping -c 2 127.0.0.1 2>/tmp/clouddevs-linux-ping.log | grep -q "0% packet loss"; then ok "ping localhost answers"; elif grep -q "Operation not permitted" /tmp/clouddevs-linux-ping.log; then ok "ping localhost skipped — raw sockets not permitted in this sandbox (works on a normal server)"; else bad "ping localhost failed"; fi
check_out "curl fetches headers" "HTTP" curl -sI https://example.com
check_out "dig resolves a name" "." dig example.com +short
check "who runs (empty output is fine — no one may be logged in)" who
echo

# --- tar round-trip (writes only to /tmp, cleans up after itself) ---
echo "-- tar round-trip --"
if tar -czf /tmp/clouddevs-linux-test.tar.gz linux/README.md 2>/dev/null && tar -tzf /tmp/clouddevs-linux-test.tar.gz 2>/dev/null | grep -q "README.md"; then ok "tar packs and lists an archive"; else bad "tar pack/list round-trip failed"; fi
rm -f /tmp/clouddevs-linux-test.tar.gz
echo
echo "-- Troubleshooting checks --"
check "lsof runs (deleted-file check)" lsof -c bash
check "systemctl status runs" systemctl status --no-pager
check "journalctl runs" journalctl --since "1 hour ago" --no-pager -n 1
check_out "hostname -I prints an address" "." hostname -I
echo

# --- The docs match the tools ---
echo "-- Docs match the tools --"
MISSING=0
for c in pwd ls grep ps top df du free ss ip ping curl dig systemctl journalctl tar find awk sed; do
  grep -q "\b$c\b" linux/daily-commands.md || { echo "FAIL: cheat sheet teaches '$c' but it is not in daily-commands.md"; MISSING=$((MISSING + 1)); }
done
if [ "$MISSING" = "0" ]; then ok "every core command in the test is taught in daily-commands.md"; else FAIL=$((FAIL + MISSING)); fi
if grep -q "first 60 seconds" linux/troubleshooting.md && grep -q "No space left" linux/troubleshooting.md; then ok "troubleshooting.md has the triage and the disk-full savior"; else bad "troubleshooting.md is missing expected sections"; fi
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
