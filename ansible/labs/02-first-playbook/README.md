# Lab 2 — First playbook: make a folder and a file

**Goal:** write your first playbook — a file that makes a folder and writes a file into it — run it, then run it again and watch it report that nothing changed.

**Time:** about 15 minutes.

## The big idea, in plain words

An ad-hoc command does one thing, once. A **playbook** writes the whole job down, so it can be run again, by anyone, with the same result. A playbook is a YAML file with a simple shape:

```yaml
- name: What this play does
  hosts: localhost        # which machines
  tasks:                  # the steps, in order
    - name: Make the folder
      ansible.builtin.file:
        path: /tmp/clouddevs-ansible
        state: directory
```

- A **play** is one block: which machines (`hosts`), and what to do on them (`tasks`).
- A **task** is one step: a name (in plain words, for the person reading it) and one **module** with its details.
- `ansible.builtin.file` with `state: directory` means "make sure this folder exists". `ansible.builtin.copy` with `content:` means "make sure this file exists with exactly this text in it".

The important idea in this lab is **idempotency**: run the playbook once and it changes things. Run it again and it checks first — the folder is already there, the file already has the right text — so it reports `changed=0`. Nothing breaks, nothing is duplicated. A playbook describes the *end state you want*, not the steps to get there, and Ansible works out what still needs doing.

## What is in this folder?

- `playbook.yml` — the playbook. Three tasks: make `/tmp/clouddevs-ansible`, write `welcome.txt` into it, and read the file back to show you what it says.

## Do it

Run everything from the `ansible/` folder:

```bash
cd ansible
```

### 1. Read the playbook first

```bash
cat labs/02-first-playbook/playbook.yml
```

Every line should make sense after the shape above. The greeting comes from a **variable** at the top of the play (`greeting: "Hello from Ansible!"`), used inside the tasks as `{{ greeting }}`. Change the variable once, and every task that uses it changes too.

### 2. Dry run — see what it *would* do

```bash
ansible-playbook labs/02-first-playbook/playbook.yml --check
```

`--check` is a dry run: Ansible goes through the motions and tells you what would change, without changing anything. Two tasks will show as "would change" (the folder and the file do not exist yet); the read-back task will be skipped or fail, because there is nothing to read yet. That is fine — dry runs are for previewing.

### 3. Run it for real

```bash
ansible-playbook labs/02-first-playbook/playbook.yml
```

You should see three tasks, each `ok` or `changed`, and a summary at the end like:

```
localhost : ok=3  changed=2  unreachable=0  failed=0
```

`changed=2` — the folder and the file were created. The read-back task only reads, so it never counts as a change. Check the result yourself:

```bash
cat /tmp/clouddevs-ansible/welcome.txt
```

### 4. Run it again — the idempotency moment

```bash
ansible-playbook labs/02-first-playbook/playbook.yml
```

Now the summary says `changed=0`. Same playbook, same machine, nothing left to do — so Ansible did nothing. This is the property that makes playbooks safe to re-run on real servers: running the setup playbook on a machine that is already set up changes nothing.

### 5. Change one thing and run it again

```bash
ansible-playbook labs/02-first-playbook/playbook.yml -e 'greeting="Hello again from Ansible!"'
```

`-e` sets a variable from the command line, overriding the one in the file. This time `changed=1` — only the file task changed, because only the file's text is different. The folder task stayed `ok`.

Mind the quotes: the value has spaces in it, so it needs double quotes *inside* the `-e` argument — `-e 'greeting="Hello again from Ansible!"'`. Without them, Ansible splits on the spaces and only `Hello` survives as the value. That is the most common `-e` mistake, and now you have already made it on purpose... or at least, you know what it looks like.

## Tidy up

```bash
rm -rf /tmp/clouddevs-ansible
```

## What you just learned

- A **playbook** is a YAML file: a play (`hosts` + `tasks`), and each **task** is one module call with a plain-words name.
- `--check` dry-runs a playbook without changing anything; `-e "name=value"` overrides a variable from the command line.
- **Idempotency**: a good playbook run twice changes things the first time and reports `changed=0` the second time. That is what makes it safe to re-run.
- `ansible.builtin.file` makes folders, `ansible.builtin.copy` writes files, `ansible.builtin.command` runs a command, `ansible.builtin.debug` prints a value.
