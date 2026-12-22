# Ansible — hands-on

## Ansible in one sentence

Ansible sets up servers for you, the same way every time, from a file you can read. You write down what a server should look like — which files, which programs, which settings — and Ansible makes it so, on one server or a hundred.

Think of it like a recipe card for a server. Without Ansible, setting up a server means typing the same long list of commands by hand, on every machine, hoping you do not miss a step. With Ansible, the recipe is a file, you run it with one command, and every machine ends up identical.

## The big picture, in plain words

A few words keep coming up. Here they are, once, in plain English:

- **Inventory** — the list of machines Ansible manages. It is a simple text file: one machine per line, grouped under headings like `[webservers]`. Your own computer can be in it too — that is how all the labs here work, so you can learn without a second machine.
- **Ad-hoc command** — a one-off command run on some machines, straight from the terminal. No file needed. `ansible all -m ping` means "ask every machine in the inventory: are you there?"
- **Module** — one small job Ansible knows how to do: `ping` (are you there?), `file` (make this folder), `copy` (put this file there), `template` (fill in a file from a pattern), `apt` (install this program). A module is the verb; everything else is the detail.
- **Playbook** — a file (written in YAML) that lists a set of jobs to run, in order, on a group of machines. This is the recipe card. A playbook is made of **plays** (which machines, and what to do on them) and each play is made of **tasks** (one module call each).
- **Task** — one step in a playbook: "make this folder", "write this file", "install this program". Each task names one module and the details it needs.
- **Variable** — a named value you can change in one place instead of editing every task: `greeting: "Hello from Ansible!"`. Variables live in the playbook, in `group_vars/` files, or on the command line with `-e`.
- **Template** — a file with blanks in it, filled in from variables when the playbook runs. Templates use a pattern language called Jinja2: `{{ greeting }}` means "put the greeting variable here". Same idea as Helm values, different tool.
- **Handler** — a task that only runs when something changed. Classic example: you change a config file, and *only then* a handler restarts the program that reads it. Handlers are listed at the bottom of a play or role, and tasks call them with `notify:`.
- **Role** — a tidy folder that bundles everything for one job: its tasks, its handlers, its templates, its default settings. Roles are how real Ansible projects stay organised — instead of one giant playbook, you have small reusable pieces. Lab 4 builds one by hand.
- **Idempotent** — the fancy word for "safe to run twice". Run a good playbook once and it changes things. Run it again and it reports `changed=0` — it checks first, and only does work that still needs doing. This is the whole point: you can re-run a playbook without fear of breaking what is already right.

## How it connects to the rest of CloudDevs

- Docker packs an app into a box. Kubernetes runs lots of boxes. Helm installs apps on Kubernetes. **Ansible sets up the machines underneath all of that** — the servers themselves: users, programs, files, settings.
- Terraform creates cloud machines; Ansible configures them once they exist. The two are a classic pair: Terraform says "make me three servers", Ansible says "now set each one up exactly like this". Terraform is still coming next in this repo — Ansible first, because you can practise it right now on your own computer.
- Everything in these labs runs on `localhost` — your own machine — so you need no cloud account and no second server. Lab 1 also shows the inventory for real servers, so the jump from "my laptop" to "ten servers" is just adding lines to one file.

## The labs

Do them in order. Each one is 15–25 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — First run](labs/01-first-run/README.md) | Write an inventory, run ad-hoc commands, and ask a machine about itself |
| [02 — First playbook](labs/02-first-playbook/README.md) | Write a playbook that makes a folder and a file — and run it twice to see idempotency |
| [03 — Variables and templates](labs/03-variables-and-templates/README.md) | Use variables from `group_vars/`, fill in a Jinja2 template, and override a value from the command line |
| [04 — Roles and handlers](labs/04-roles-and-handlers/README.md) | Build a reusable role by hand, and make a handler that only runs when a file actually changed |
| [05 — Deploy a web app](labs/05-deploy-a-web-app/README.md) | Put it all together: deploy the hello app with Ansible, check it answers, and re-run to prove nothing breaks |

## What you need

- A Linux machine (or macOS) — Ansible runs on your own computer, no server needed for these labs.
- Ansible installed. It is just a Python program:

```bash
# Ubuntu / Debian
sudo apt update && sudo apt install ansible

# Or with pip (works on most systems, no sudo needed for a user install)
pip install ansible-core

# Check it works
ansible --version
ansible-playbook --version
```

- Python 3 — Ansible needs it on the machine you run it from, and on every machine it manages. Most Linux systems already have it.
- The labs run everything in `/tmp/clouddevs-ansible`, so nothing on your real system gets changed. Lab 5 starts a small Python web app on port 8000 and stops it again in the tidy-up.

## How to run a lab

Run the commands **from this `ansible/` folder**, not from inside a lab folder — that way Ansible finds `ansible.cfg` and `inventory.ini` here automatically:

```bash
cd ansible
ansible-playbook labs/02-first-playbook/playbook.yml
```

If you do run a command from somewhere else, add `-i` to point at the inventory: `ansible-playbook -i inventory.ini labs/02-first-playbook/playbook.yml`.

## The commands you will use most

```bash
ansible all -m ping                                # are all my machines there?
ansible all --list-hosts                           # which machines are in the inventory?
ansible localhost -m setup -a "filter=ansible_distribution"  # ask a machine about itself
ansible-playbook labs/02-first-playbook/playbook.yml          # run a playbook
ansible-playbook playbook.yml --check              # dry run: what WOULD change, without changing anything
ansible-playbook playbook.yml --check --diff       # dry run, and show what would change, line by line
ansible-playbook playbook.yml -e 'greeting="Hi there"'    # run it with a different value for a variable
ansible-playbook playbook.yml --tags setup         # run only the tasks tagged "setup"
ansible-inventory --list                           # see the whole inventory, as Ansible reads it
ansible-galaxy init myrole                         # start a new role folder (Lab 4 does it by hand instead)
```

`--check` (dry run) is your best friend when learning: it shows what a playbook would do before it does it.

## A note on names

Two names keep appearing, and they are easy to mix up:

- The **inventory name** is the machine — `localhost`, `web1`. It is how you address a machine.
- The **group name** is a set of machines — `webservers`, `local`. Playbooks usually target a group, not one machine, so the same playbook works on one server or fifty.

A playbook says `hosts: webservers`; the inventory says which machines are in `webservers`. Change the inventory, and the same playbook sets up a different set of machines.

## After Ansible

Next up is Terraform (`../terraform/`). That is the same "write down what you want, then make it real" idea, but for creating cloud infrastructure — servers, networks, databases — instead of configuring machines that already exist. Terraform makes the servers; Ansible sets them up.

## Testing

See `TESTING.md` for what the test script at `scripts/test-on-linux-server.sh` checks. Unlike the Docker, Kubernetes and Helm labs, these playbooks were actually run end-to-end in Teddy's VM with ansible-core 2.21.7 — all 36 checks pass, including the idempotency and handler checks. The full test on your Linux server still waits for server access, and the script is ready for it.
