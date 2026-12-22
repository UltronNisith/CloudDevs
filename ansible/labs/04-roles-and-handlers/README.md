# Lab 4 — Roles and handlers: tidy, reusable pieces

**Goal:** take the greeting job from Lab 2 and turn it into a **role** — a tidy folder with its own tasks, template and settings — plus a **handler** that only runs when the file actually changed.

**Time:** about 25 minutes.

## The big idea, in plain words

A playbook that does one job is fine. A playbook that sets up a whole server grows into hundreds of lines, and then nobody can find anything. **Roles** are how Ansible projects stay organised: instead of one giant file, you split the work into small folders, one per job — a `web` role, a `database` role, a `users` role. A playbook then just lists the roles it needs, like a playlist.

A role is a folder with a fixed shape:

```
roles/greeting/
  tasks/main.yml       # the steps (what to do)
  handlers/main.yml    # the steps that run only when asked (what to do after a change)
  templates/           # the files with blanks in them
  defaults/main.yml    # the fallback settings for this role
```

- `tasks/main.yml` runs when the role runs. It can use the role's own templates (`templates/greeting.txt.j2`) just by name — Ansible finds them inside the role.
- `defaults/main.yml` holds the role's fallback values. Anything can override them — `group_vars/`, the playbook, `-e` — in the same layer order Lab 3 showed. Defaults are the lowest layer, so they only apply when nobody else sets the value.
- A **handler** is a task that waits. It only runs when another task says `notify:` with its name — and only if that task actually *changed* something. The classic use: a task writes a new config file, and the handler restarts the program that reads it. If the file was already right, nothing changed, nobody notifies, and the program keeps running untouched.

In this lab the "program" is small on purpose: the handler appends a line to a `restarts.log` file, standing in for a real restart. The point is the *pattern* — change the file, handler fires; file already right, handler stays quiet — and you can see it in the log.

## What is in this folder?

- `playbook.yml` — one play that uses the `greeting` role, then shows the file and the restart log.
- `roles/greeting/tasks/main.yml` — make the folder, write the greeting file from the template, notify the handler.
- `roles/greeting/handlers/main.yml` — the "restart" handler: appends a timestamped line to `restarts.log`.
- `roles/greeting/templates/greeting.txt.j2` — the greeting file, with `{{ greeting }}` in it.
- `roles/greeting/defaults/main.yml` — the fallback greeting for this role.

There is a shortcut, `ansible-galaxy init greeting`, that generates a role folder with every possible subfolder — but like `helm create`, it hides the shape under extras. This lab writes the role by hand, trimmed to the essentials, so every folder is one you understand. Once you have done it once, `ansible-galaxy` makes sense as a time-saver. (Galaxy is also the public shop where people publish roles, the same way Helm has chart repositories.)

## Do it

Run everything from the `ansible/` folder:

```bash
cd ansible
```

### 1. Read the role first

```bash
find labs/04-roles-and-handlers/roles -type f | sort
cat labs/04-roles-and-handlers/roles/greeting/tasks/main.yml
cat labs/04-roles-and-handlers/roles/greeting/handlers/main.yml
cat labs/04-roles-and-handlers/playbook.yml
```

Notice the playbook itself is tiny — it just says `roles: [greeting]`. All the work lives inside the role. And notice the task that writes the file ends with `notify: Restart the greeting app`. That is the whole handler mechanism: a task names a handler, and Ansible runs it at the end of the play — but only if the task changed something.

One thing to spot: the greeting you will see is "Hello from Ansible!", not the role's default "Hello from the greeting role!". That is because `group_vars/all.yml` also sets `greeting`, and that layer beats role defaults (Lab 3's order). The default only applies when nothing else sets the value — try deleting the `greeting:` line from `group_vars/all.yml` some time and watch the role default appear.

### 2. Run it — the handler should fire

```bash
ansible-playbook labs/04-roles-and-handlers/playbook.yml
cat /tmp/clouddevs-ansible/restarts.log
```

The file was new, so the task changed it, so the handler fired, and the log has one line. The summary will show the handler in the list of tasks that ran.

### 3. Run it again — the handler should stay quiet

```bash
ansible-playbook labs/04-roles-and-handlers/playbook.yml
cat /tmp/clouddevs-ansible/restarts.log
```

`changed=0`, and the log still has exactly one line. The template already produces this file, so nothing changed, nothing notified, and the handler never ran. That is the behaviour you want on a real server: re-running the setup playbook must not restart services that are already fine.

### 4. Change the greeting — the handler fires again

```bash
ansible-playbook labs/04-roles-and-handlers/playbook.yml -e 'greeting="Hello from a new value!"'
cat /tmp/clouddevs-ansible/restarts.log
```

The `-e` value overrides the role default, the file changes, the handler fires, and the log gains a second line. Change the value, handler runs. Same value, handler rests. That is the whole contract.

## Tidy up

```bash
rm -rf /tmp/clouddevs-ansible
```

## What you just learned

- A **role** is a folder — `tasks/`, `handlers/`, `templates/`, `defaults/` — that bundles one job so a playbook can reuse it by name.
- `defaults/main.yml` is the lowest layer of variables: a fallback that anything else can override.
- A **handler** only runs when a task that changed something says `notify:` with its name. No change, no handler — so re-running a playbook never restarts a service for no reason.
- `ansible-galaxy init` scaffolds a role; Galaxy is also the public place to find roles other people wrote.
