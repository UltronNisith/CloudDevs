# Testing the Ansible labs on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash ansible/scripts/test-on-linux-server.sh
```

## What it checks

1. **Prerequisites** — `ansible`, `ansible-playbook` and `python3` are installed.
2. **YAML is valid** — every `.yml` / `.yaml` playbook, variables and role file parses cleanly, and every Jinja2 template renders with test values.
3. **Lab 1** — the inventory lists `localhost`, and `ansible all -m ping` answers `pong`.
4. **Lab 2** — the playbook creates the welcome folder and file, a second run reports `changed=0`, and `-e` changes only the file.
5. **Lab 3** — the template renders a page with the greeting, the machine name and the operating system in it, and `-e` overrides the greeting.
6. **Lab 4** — the role writes the greeting file, the handler fires on the first run (one line in `restarts.log`), stays quiet on the second run, and fires again when the greeting changes.
7. **Lab 5** — the app deploys, answers `Hello from Ansible!` on port 8000, a second run starts no second copy of the app, and the app stops cleanly.

## What it needs

- A Linux server with Ansible installed (see the Ansible README for install commands) and Python 3.
- No sudo, no cloud account, no second machine: every lab runs on `localhost` and only writes under `/tmp/clouddevs-ansible`.
- Port 8000 free for Lab 5.

## What it does not do

- It does not install software. If `ansible` is missing, it says so and stops — install it with the commands in the Ansible README first.
- It only touches `/tmp/clouddevs-ansible` and the app process it starts on port 8000, and it cleans both up at the end.

## Status

The playbooks were run end-to-end in Teddy's VM with ansible-core 2.21.7 (installed in a virtualenv, since Ansible is not part of the base VM): Labs 1–5 all pass there, including the idempotency and handler checks. The full test on Saha's Linux server still waits for his server access — the script is ready and waiting for it.
