# Lab 1 — First run: the inventory and ad-hoc commands

**Goal:** write the list of machines Ansible manages, ask one if it is there, and run a one-off command on it — no files to write yet, just the terminal.

**Time:** about 15 minutes.

## The big idea, in plain words

Before Ansible can do anything, it needs to know **which machines** it manages. That list is called the **inventory**, and it is just a text file: one machine per line, grouped under headings in square brackets.

```ini
[local]
localhost ansible_connection=local

[webservers]
web1.example.com
web2.example.com
```

- `localhost` is your own computer. `ansible_connection=local` tells Ansible "do not use SSH for this one — just run the commands here".
- `webservers` is a **group**. A playbook can say "do this on `webservers`" and Ansible does it on every machine in the group. One server today, fifty tomorrow — the playbook does not change.
- The inventory for these labs is already written, at `../../inventory.ini`. Open it and read it — it is the same shape as above, with the real-server lines commented out so the labs run on your own machine.

An **ad-hoc command** is a one-off job run straight from the terminal, without writing a file. It is how you check things quickly: "are you there?", "how much disk is free?", "what version of Python do you have?".

## Do it

Run everything from the `ansible/` folder, so Ansible finds `ansible.cfg` and `inventory.ini` on its own:

```bash
cd ansible
```

### 1. Which machines does Ansible know about?

```bash
ansible all --list-hosts
ansible-inventory --list
```

The first command lists the machines. The second shows the whole inventory as Ansible reads it — groups, machines, and variables — in JSON. If you edit the inventory file, run this again to check Ansible sees what you expect.

### 2. Are you there? — the ping module

```bash
ansible all -m ping
ansible localhost -m ping
```

`-m ping` means "use the `ping` module". This is not a network ping — it is Ansible asking the machine to run a tiny Python check and answer. A green `SUCCESS` with `"ping": "pong"` means Ansible can reach and talk to the machine.

Try it on a group instead of a single machine:

```bash
ansible local -m ping
ansible webservers -m ping
```

`local` answers (it has `localhost` in it). `webservers` has no machines yet — its lines are commented out — so Ansible will tell you there are no hosts matched. That is expected. Uncomment a real server in `inventory.ini` when you have one, and the same command will reach it.

### 3. Run a one-off command

```bash
ansible all -m command -a "uptime"
ansible all -m command -a "df -h / | tail -1"
```

`-m command` runs a shell command on the machine, and `-a` gives it the details (the command itself). The output comes back with the machine's name on the left, so with ten machines you can see all ten answers at once. This is already useful — checking disk space on fifty servers is one command instead of fifty logins.

### 4. Ask a machine about itself

```bash
ansible localhost -m setup -a "filter=ansible_distribution*"
ansible localhost -m setup -a "filter=ansible_processor*"
```

The `setup` module collects **facts**: what operating system it is, how many CPUs, how much memory, what the hostname is. Ansible gathers these automatically at the start of every playbook run, and Lab 3 uses them in a template. The `filter=` part just keeps the output short — without it, you get everything, which is a lot.

### 5. See what a module can do

```bash
ansible-doc file
ansible-doc copy
```

`ansible-doc` prints the help for a module: what it does, what settings it takes, and examples. Whenever a lab uses a module you have not seen, this is the fastest way to understand it.

## What you just learned

- The **inventory** is the list of machines, in groups, in `inventory.ini`. `localhost` with `ansible_connection=local` means "this machine, no SSH".
- An **ad-hoc command** is `ansible <who> -m <module> -a "<details>"` — one job, straight from the terminal.
- `ping` checks Ansible can talk to a machine; `command` runs a shell command; `setup` collects facts about a machine.
- `ansible-doc <module>` is the built-in help for any module.

## Tidy up

Nothing to tidy up — ad-hoc commands only read things here, they changed nothing.
