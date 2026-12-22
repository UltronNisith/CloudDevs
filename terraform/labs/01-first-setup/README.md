# Lab 1 — First setup: init, plan, apply, destroy

**Goal:** write your first Terraform files, create a real file with them, change it, and tear it all down again — the whole Terraform loop in 15 minutes.

**Time:** about 15 minutes.

## The big idea, in plain words

Terraform works in a loop, and this lab is the whole loop:

1. **Write** — describe what you want in `.tf` files. Here: one file on your computer, with a greeting in it.
2. **`terraform init`** — download the providers (the plug-ins that know how to make things) and set up the state. You run this once per folder, and again whenever you add a provider.
3. **`terraform plan`** — dry run. Terraform reads your files, reads its state notebook, and shows what *would* change. Nothing is created yet.
4. **`terraform apply`** — make it real. Terraform does what the plan said, then writes the result into the state.
5. **`terraform destroy`** — remove everything Terraform made, and empty the state again.

The files in this lab use two providers, both free and local — nothing touches a cloud:

- `local` — makes files on your own computer (`local_file`).
- `null` — does nothing by itself, but a `null_resource` is a handy placeholder to practise with: it has no real thing behind it, so you can learn the workflow without creating anything at all.

## What is in this folder?

- `main.tf` — the providers, the `local_file` resource, and a `null_resource` that depends on the file.
- `variables.tf` — two variables: the greeting, and where to put the file.
- `outputs.tf` — two outputs: the file's path, and the greeting it holds.

## Do it

Run everything from inside this lab's folder:

```bash
cd terraform/labs/01-first-setup
```

### 1. Read the files first

```bash
cat main.tf variables.tf outputs.tf
```

Three things to notice:

- `resource "local_file" "welcome"` — the type is `local_file`, the name is `welcome`. Its address is `local_file.welcome`, and the output uses that address to show the file's path.
- `variable "greeting"` has a `default`, so the lab works without you passing anything. Variables without a default must be given a value, or Terraform asks you for one.
- `depends_on = [local_file.welcome]` on the `null_resource` — Terraform usually works out the order itself from the references, but `depends_on` says it out loud: make the file first.

### 2. Initialise — download the providers

```bash
terraform init
```

Terraform downloads the `local` and `null` providers into a `.terraform/` folder (that folder is in `.gitignore` — never commit it) and creates a lock file, `.terraform.lock.hcl`, which records the exact provider versions. Commit the lock file: it is how everyone on a team gets the same providers.

### 3. Dry run

```bash
terraform plan
```

You will see `Plan: 2 to add, 0 to change, 0 to destroy.` — two things will be created, nothing changed or destroyed. Read the plan: it shows the file's path and the exact text it will hold. If a plan surprises you, fix the files and plan again. Never apply a plan you have not read.

### 4. Apply it

```bash
terraform apply
```

Terraform asks `Do you want to perform these actions?` — type `yes`. Then check the result yourself:

```bash
cat /tmp/clouddevs-terraform/welcome.txt
terraform show
terraform state list
```

`terraform show` prints the state in plain words; `terraform state list` lists the two things in it: `local_file.welcome` and `null_resource.announce`.

### 5. Change it — and watch the plan change

```bash
terraform apply -var 'greeting="Hello again from Terraform!"'
```

This time the plan says `1 to change` — only the file changes, because only its text is different. The `null_resource` has the greeting in its `triggers`, so it is replaced too: Terraform destroys it and creates it again, because a trigger changed. (Triggers are how you say "redo this thing when that value changes".)

Note the quotes: the value has spaces, so it needs double quotes inside the `-var` argument — the same gotcha as Ansible's `-e` in the Ansible labs.

### 6. Destroy it

```bash
terraform destroy
```

Type `yes`. The file is deleted, the state is empty, and the folder is back to how it started. Check:

```bash
ls /tmp/clouddevs-terraform 2>&1
terraform state list
```

## What you just learned

- The loop: **write → `init` → `plan` → `apply` → `destroy`**.
- A **provider** is a plug-in (`local`, `null`, `aws`); a **resource** is one thing it manages, addressed as `type.name`.
- **Variables** have defaults or must be given; **outputs** print values after a run.
- `terraform plan` is a dry run — read it before you apply. `terraform show` and `terraform state list` show you what the state holds.
- `-var 'name="value with spaces"'` passes a value on the command line (quotes inside, because of the spaces).
