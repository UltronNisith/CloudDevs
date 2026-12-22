# Lab 3 — Variables and templates: one value, many places

**Goal:** move the values out of the playbook into a shared variables file, fill in a file from a template, and override a value from the command line without editing anything.

**Time:** about 20 minutes.

## The big idea, in plain words

Lab 2 kept its values inside the playbook (`greeting: "Hello from Ansible!"` at the top). That works for one playbook, but the moment two playbooks need the same greeting, you are editing it in two places — and they will drift apart.

**Variables** fix that. Ansible looks for them in several places, in a fixed order — and a value set later in that order wins:

1. **Role defaults** — the fallback, used if nothing else sets the value.
2. **`group_vars/all.yml`** — values for every machine in the inventory. This is where shared settings live. The file is already written, at `../../group_vars/all.yml`: `greeting`, `app_name` and `port`.
3. **The playbook's own `vars:`** — values for just this playbook.
4. **The command line** (`-e 'greeting="Hi there"'`) — wins over everything, for one run only.

A **template** is the same idea for files. Instead of writing the whole file text inside the playbook (like Lab 2's `copy` task), you write a file with blanks — `{{ greeting }}` — and Ansible fills them in when it runs. The blanks use a pattern language called **Jinja2**. You have already seen its cousin: Helm templates use `{{ .Values.greeting }}` for the same job.

Templates also get **facts** for free. Ansible collects facts about each machine before a playbook runs (Lab 1's `setup` module), and a template can use them: `{{ ansible_hostname }}` is the machine's name, `{{ ansible_distribution }}` is its operating system. One template, different result on every machine — the file is personalised per server without a single `if`.

## What is in this folder?

- `playbook.yml` — makes the folder, fills in the template, and shows the result.
- `templates/welcome.html.j2` — the template: a small web page with `{{ greeting }}`, `{{ app_name }}`, `{{ port }}`, `{{ ansible_hostname }}` and `{{ ansible_distribution }}` in it.
- `../../group_vars/all.yml` — the shared variables this lab reads (not in this folder, because it belongs to the whole inventory).

## Do it

Run everything from the `ansible/` folder:

```bash
cd ansible
```

### 1. Read the variables and the template first

```bash
cat group_vars/all.yml
cat labs/03-variables-and-templates/templates/welcome.html.j2
cat labs/03-variables-and-templates/playbook.yml
```

Notice what the playbook does *not* contain: no greeting text, no port number. All of that lives in `group_vars/all.yml` and in the template. The playbook only says *where* the finished file goes.

### 2. Dry run, and see the difference

```bash
ansible-playbook labs/03-variables-and-templates/playbook.yml --check --diff
```

`--diff` shows, line by line, what would change inside the file — you will see the template's blanks filled in with the real values. This is the best way to check a template before it touches a real file.

### 3. Run it

```bash
ansible-playbook labs/03-variables-and-templates/playbook.yml
cat /tmp/clouddevs-ansible/welcome.html
```

The page says hello, names the app, and names the machine and operating system it ran on — all filled in from variables and facts.

### 4. Override one value from the command line

```bash
ansible-playbook labs/03-variables-and-templates/playbook.yml -e 'greeting="Hello from the command line!"'
cat /tmp/clouddevs-ansible/welcome.html
```

Only the greeting changed. You did not edit the playbook, the template, or the variables file — the command-line value won for this run only. Run it again without `-e` and the greeting goes back to the one in `group_vars/all.yml`. This is how the same playbook serves a test server and a real server: same files, different `-e` values.

### 5. Run it again — idempotency, again

```bash
ansible-playbook labs/03-variables-and-templates/playbook.yml
```

`changed=0`. The template already produces exactly this file, so Ansible leaves it alone.

## Tidy up

```bash
rm -rf /tmp/clouddevs-ansible
```

## What you just learned

- Variables live in layers: role defaults, `group_vars/all.yml`, the playbook's `vars:`, and the command line with `-e` — later layers win.
- A **template** (`templates/*.j2`) is a file with `{{ variable }}` blanks, filled in by Ansible — same idea as Helm values, in Jinja2.
- **Facts** like `ansible_hostname` and `ansible_distribution` are collected automatically and usable in any template.
- `--check --diff` previews exactly what a template would write, line by line, before anything changes.
