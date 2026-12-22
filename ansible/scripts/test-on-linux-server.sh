#!/usr/bin/env bash
# Test every Ansible lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash ansible/scripts/test-on-linux-server.sh
# Safe by design: every lab runs on localhost and only writes under
# /tmp/clouddevs-ansible, plus a small app on port 8000 in Lab 5.
# It cleans both up at the end. Does not install software.
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-ansible-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-ansible-test.log)"; fi
}

cleanup() {
  if [ -f /tmp/clouddevs-ansible/app/app.pid ]; then
    kill "$(cat /tmp/clouddevs-ansible/app/app.pid)" >/dev/null 2>&1 || true
  fi
  rm -rf /tmp/clouddevs-ansible
}
trap cleanup EXIT

echo "== CloudDevs Ansible labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if ansible --version >/dev/null 2>&1; then ok "ansible is installed ($(ansible --version | head -1))"; else bad "ansible is not installed (see the Ansible README for install commands)"; exit 1; fi
if ansible-playbook --version >/dev/null 2>&1; then ok "ansible-playbook is installed"; else bad "ansible-playbook is not installed"; exit 1; fi
if python3 --version >/dev/null 2>&1; then ok "python3 is installed ($(python3 --version))"; else bad "python3 is not installed"; exit 1; fi
echo

# Playbooks run from the ansible/ folder, so ansible.cfg and
# inventory.ini are found automatically.
cd ansible || exit 1

# --- YAML is valid, and templates render ---
echo "-- Syntax --"
if python3 -c "
import glob, yaml
files = sorted(glob.glob('**/*.yml', recursive=True) + glob.glob('**/*.yaml', recursive=True))
for f in files:
    list(yaml.safe_load_all(open(f)))
print('all YAML files parse:', len(files))
" >/tmp/clouddevs-ansible-test.log 2>&1; then ok "all YAML files parse"; else bad "a YAML file does not parse (see /tmp/clouddevs-ansible-test.log)"; fi
if ansible-playbook labs/02-first-playbook/playbook.yml --syntax-check >/dev/null 2>&1; then ok "Lab 2 playbook passes --syntax-check"; else bad "Lab 2 playbook fails --syntax-check"; fi
if ansible-playbook labs/03-variables-and-templates/playbook.yml --syntax-check >/dev/null 2>&1; then ok "Lab 3 playbook passes --syntax-check"; else bad "Lab 3 playbook fails --syntax-check"; fi
if ansible-playbook labs/04-roles-and-handlers/playbook.yml --syntax-check >/dev/null 2>&1; then ok "Lab 4 playbook passes --syntax-check"; else bad "Lab 4 playbook fails --syntax-check"; fi
if ansible-playbook labs/05-deploy-a-web-app/playbook.yml --syntax-check >/dev/null 2>&1; then ok "Lab 5 playbook passes --syntax-check"; else bad "Lab 5 playbook fails --syntax-check"; fi
echo

# --- Lab 1: first run ---
echo "-- Lab 1: first run --"
if ansible all --list-hosts 2>/dev/null | grep -q "localhost"; then ok "Lab 1 inventory lists localhost"; else bad "Lab 1 inventory does not list localhost"; fi
if ansible all -m ping 2>/dev/null | grep -q "pong"; then ok "Lab 1 ping answers pong"; else bad "Lab 1 ping did not answer pong"; fi
if ansible localhost -m setup -a "filter=ansible_distribution" 2>/dev/null | grep -q "ansible_distribution"; then ok "Lab 1 setup returns facts"; else bad "Lab 1 setup did not return facts"; fi
echo

# --- Lab 2: first playbook ---
echo "-- Lab 2: first playbook --"
check "Lab 2 playbook runs" ansible-playbook labs/02-first-playbook/playbook.yml
if [ -f /tmp/clouddevs-ansible/welcome.txt ] && grep -q "Hello from Ansible!" /tmp/clouddevs-ansible/welcome.txt; then ok "Lab 2 welcome file says the greeting"; else bad "Lab 2 welcome file is missing or wrong"; fi
if ansible-playbook labs/02-first-playbook/playbook.yml 2>/dev/null | grep -q "changed=0"; then ok "Lab 2 second run reports changed=0 (idempotent)"; else bad "Lab 2 second run did not report changed=0"; fi
check "Lab 2 -e changes the greeting" ansible-playbook labs/02-first-playbook/playbook.yml -e 'greeting="Hello again from Ansible!"'
if grep -q "Hello again from Ansible!" /tmp/clouddevs-ansible/welcome.txt; then ok "Lab 2 -e greeting took effect"; else bad "Lab 2 -e greeting did not take effect"; fi
rm -rf /tmp/clouddevs-ansible
echo

# --- Lab 3: variables and templates ---
echo "-- Lab 3: variables and templates --"
check "Lab 3 playbook runs" ansible-playbook labs/03-variables-and-templates/playbook.yml
if grep -q "Hello from Ansible!" /tmp/clouddevs-ansible/welcome.html && grep -q "$(hostname)" /tmp/clouddevs-ansible/welcome.html; then ok "Lab 3 page has the greeting and the machine name"; else bad "Lab 3 page is missing the greeting or machine name"; fi
check "Lab 3 -e overrides the greeting" ansible-playbook labs/03-variables-and-templates/playbook.yml -e 'greeting="Hello from the command line!"'
if grep -q "Hello from the command line!" /tmp/clouddevs-ansible/welcome.html; then ok "Lab 3 -e greeting took effect"; else bad "Lab 3 -e greeting did not take effect"; fi
# The -e override lasts one run only: a plain run should change the
# greeting back to the group_vars value, and the run after that is idle.
check "Lab 3 plain run restores the greeting" ansible-playbook labs/03-variables-and-templates/playbook.yml
if grep -q "Hello from Ansible!" /tmp/clouddevs-ansible/welcome.html; then ok "Lab 3 greeting is back to the group_vars value"; else bad "Lab 3 greeting did not go back to the group_vars value"; fi
if ansible-playbook labs/03-variables-and-templates/playbook.yml 2>/dev/null | grep -q "changed=0"; then ok "Lab 3 next run reports changed=0 (idempotent)"; else bad "Lab 3 next run did not report changed=0"; fi
rm -rf /tmp/clouddevs-ansible
echo

# --- Lab 4: roles and handlers ---
echo "-- Lab 4: roles and handlers --"
check "Lab 4 playbook runs" ansible-playbook labs/04-roles-and-handlers/playbook.yml
if [ -f /tmp/clouddevs-ansible/greeting.txt ] && grep -q "Hello from Ansible!" /tmp/clouddevs-ansible/greeting.txt; then ok "Lab 4 role wrote the greeting file"; else bad "Lab 4 greeting file is missing or wrong"; fi
if [ -f /tmp/clouddevs-ansible/restarts.log ] && [ "$(wc -l < /tmp/clouddevs-ansible/restarts.log)" = "1" ]; then ok "Lab 4 handler fired once on the first run"; else bad "Lab 4 handler did not fire exactly once on the first run"; fi
check "Lab 4 playbook runs again" ansible-playbook labs/04-roles-and-handlers/playbook.yml
if [ "$(wc -l < /tmp/clouddevs-ansible/restarts.log)" = "1" ]; then ok "Lab 4 handler stayed quiet on the second run"; else bad "Lab 4 handler fired again on the second run"; fi
check "Lab 4 -e changes the greeting" ansible-playbook labs/04-roles-and-handlers/playbook.yml -e 'greeting="Hello from a new value!"'
if [ "$(wc -l < /tmp/clouddevs-ansible/restarts.log)" = "2" ]; then ok "Lab 4 handler fired again when the greeting changed"; else bad "Lab 4 handler did not fire when the greeting changed"; fi
rm -rf /tmp/clouddevs-ansible
echo

# --- Lab 5: deploy a web app ---
echo "-- Lab 5: deploy a web app --"
check "Lab 5 playbook runs" ansible-playbook labs/05-deploy-a-web-app/playbook.yml
sleep 1
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello from Ansible!"; then ok "Lab 5 app answers 'Hello from Ansible!'"; else bad "Lab 5 app did not answer 'Hello from Ansible!'"; fi
FIRST_PID="$(cat /tmp/clouddevs-ansible/app/app.pid)"
if ps -p "$FIRST_PID" >/dev/null 2>&1; then ok "Lab 5 app process is running"; else bad "Lab 5 app process is not running"; fi
check "Lab 5 playbook runs again" ansible-playbook labs/05-deploy-a-web-app/playbook.yml
SECOND_PID="$(cat /tmp/clouddevs-ansible/app/app.pid)"
if [ "$FIRST_PID" = "$SECOND_PID" ] && ps -p "$SECOND_PID" >/dev/null 2>&1; then ok "Lab 5 second run started no second copy of the app"; else bad "Lab 5 second run changed the app process"; fi
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello from Ansible!"; then ok "Lab 5 app still answers after the second run"; else bad "Lab 5 app stopped answering after the second run"; fi
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
