# Lab 3 — Modules: build it once, use it twice

**Goal:** take the greeting job from Labs 1–2 and turn it into a **module** — a tidy folder you can call twice with different inputs — the Terraform version of an Ansible role.

**Time:** about 25 minutes.

## The big idea, in plain words

A playbook that does one job is fine. A Terraform setup that does one job is fine too — until it grows into hundreds of lines, and then nobody can find anything. **Modules** are how Terraform projects stay organised: instead of one giant set of files, you split the work into small folders, one per job — a `network` module, a `web-server` module, a `database` module. The main files then just list the modules they need, like a playlist.

A module is a folder with a fixed shape — the same three files you already know:

```
modules/greeting/
  main.tf        # the resources (what it makes)
  variables.tf   # the inputs (what you can change)
  outputs.tf     # the outputs (what it gives back)
```

You call a module with a `module` block:

```hcl
module "dev_greeting" {
  source   = "./modules/greeting"
  greeting = "Hello from dev!"
}
```

- `source` says where the module lives. `"./modules/greeting"` is a folder on your disk. It can also be a Git repository (`source = "github.com/UltronNisith/terraform-modules//greeting?ref=v1.0"`) or the public Terraform Registry (`source = "terraform-aws-modules/vpc/aws"` with a `version`). Same call, different source — that is how teams share modules.
- The other lines are the module's **inputs**: values for its variables. Inside the module, they are `var.greeting` and friends — exactly like variables in the main files.
- The module's **outputs** come back as `module.dev_greeting.welcome_path`. The main files use them the same way they use any other value.

This lab calls the same module twice — `dev_greeting` and `prod_greeting` — with different greetings and different output folders. Two environments, one module, no copy-paste.

## What is in this folder?

- `main.tf` — calls the module twice and collects the outputs.
- `variables.tf` / `outputs.tf` — the main files' own variables and outputs (the outputs just pass through the modules' outputs).
- `modules/greeting/main.tf` — the module: a `local_file` and a `null_resource`, the same shape as Lab 1.
- `modules/greeting/variables.tf` — the module's inputs: `greeting`, `app_name`, `output_dir`.
- `modules/greeting/outputs.tf` — the module's outputs: the file path and the greeting.

## Do it

Run everything from inside this lab's folder:

```bash
cd terraform/labs/03-modules
terraform init
```

### 1. Read the module first

```bash
cat modules/greeting/main.tf modules/greeting/variables.tf modules/greeting/outputs.tf
cat main.tf
```

Notice the module's files look exactly like Lab 1's files, just in a folder of their own. Nothing inside the module knows whether it is being called for dev or for prod — it only knows its inputs. And notice the main file: two `module` blocks, same `source`, different values. The module is a template; the blocks are the two copies.

### 2. Plan — and read what it will make

```bash
terraform plan
```

Four things to add: two files (one per module call) and two `null_resource`s. Each resource's address shows which module call it belongs to: `module.dev_greeting.local_file.welcome` and `module.prod_greeting.local_file.welcome`. Same module, two addresses, two separate things in the state.

### 3. Apply it

```bash
terraform apply -auto-approve
cat /tmp/clouddevs-terraform/dev/welcome.txt
cat /tmp/clouddevs-terraform/prod/welcome.txt
terraform output
```

Two folders, two greetings, one module. The outputs show both file paths, passed through from the modules.

### 4. Change one input — only that copy changes

```bash
terraform apply -auto-approve -var 'dev_greeting="Hello again from dev!"'
cat /tmp/clouddevs-terraform/dev/welcome.txt
cat /tmp/clouddevs-terraform/prod/welcome.txt
```

Only the dev file changed. The prod copy was untouched — because modules are independent copies, not shared state. This is the property that makes modules safe: changing dev can never accidentally change prod.

### 5. Try a third copy, by hand

Add a third block to `main.tf` — a `staging_greeting` with its own greeting and folder — then run `terraform plan` again. The plan shows only the new copy being added. That is the whole workflow for a new environment: one block, one plan, one apply.

## Tidy up

```bash
terraform destroy -auto-approve
```

## What you just learned

- A **module** is a folder of Terraform files — `main.tf`, `variables.tf`, `outputs.tf` — that does one job.
- You call it with a `module` block: `source` says where it lives, the other lines are its inputs, and `module.<name>.<output>` reads its outputs.
- `source` can be a local folder (`./modules/greeting`), a Git repository, or the Terraform Registry — same call, different source.
- Calling a module twice makes two independent copies in the state (`module.dev_greeting...` and `module.prod_greeting...`). Changing one never touches the other.
- Modules are Terraform's version of Ansible roles: the reusable piece that keeps big setups tidy.
