# Lab 2 — Variables and inputs: every way to pass a value in

**Goal:** learn all the ways Terraform takes a value — files, command line, environment — which one wins when several are set, and how to handle a value that must stay secret.

**Time:** about 20 minutes.

## The big idea, in plain words

Lab 1 had two variables with defaults. Real setups have dozens, and the values change per environment: dev says one thing, prod says another, and a password must never be written in a file that gets committed. Terraform takes values from five places, and when several are set, the **later one in this list wins**:

1. **Variable defaults** — the `default = ...` in `variables.tf`. The fallback, used when nothing else sets the value.
2. **`TF_VAR_` environment variables** — `TF_VAR_greeting="Hi"` sets the `greeting` variable. Handy in scripts and CI, where files are awkward.
3. **`terraform.tfvars`** — a file in the same folder, automatically loaded. This is where the values for *this* setup live. The one here only holds a greeting — safe to commit.
4. **`.auto.tfvars` files** — any file ending in `.auto.tfvars` is also loaded automatically, in alphabetical order. Teams use these for values shared across setups.
5. **`-var-file` files** — `-var-file="dev.tfvars"` loads that file for one run. This is how you switch environments: same code, `dev.tfvars` for dev, `prod.tfvars` for prod.
6. **`-var` on the command line** — `-var 'greeting="Hi"'` wins over everything, for one run only.

And one more rule that sits above all of them: a **sensitive** variable (`sensitive = true`) is never printed in plans or outputs — Terraform shows `(sensitive value)` instead. That keeps a password out of your terminal and your logs. But be clear about what it does *not* do: the value is still stored in the state file, in plain text. Sensitive hides it from the screen, not from the state — which is why Lab 4 encrypts remote state.

## What is in this folder?

- `main.tf` — writes a welcome file from the variables, and a `null_resource` whose triggers include the sensitive token (so you can see it hidden in the plan).
- `variables.tf` — five variables: `greeting`, `app_name`, `port` (a number, with a validation rule), `environment` (only `dev`, `staging` or `prod` allowed), and `api_token` (sensitive).
- `terraform.tfvars` — the values loaded automatically: the greeting and the environment.
- `dev.tfvars` / `prod.tfvars` — one file per environment, with different greetings and ports.
- `outputs.tf` — the file path, the greeting, and the environment.

## Do it

Run everything from inside this lab's folder:

```bash
cd terraform/labs/02-variables-and-inputs
terraform init
```

### 1. The defaults — and `terraform.tfvars` beating them

```bash
terraform plan
```

The plan shows the greeting from `terraform.tfvars` ("Hello from terraform.tfvars!"), not the default in `variables.tf`. The file in the folder beat the default. Apply it and check:

```bash
terraform apply -auto-approve
cat /tmp/clouddevs-terraform/welcome.txt
```

### 2. Switch environments with `-var-file`

```bash
terraform plan -var-file="dev.tfvars"
terraform apply -auto-approve -var-file="dev.tfvars"
cat /tmp/clouddevs-terraform/welcome.txt
```

Now the greeting and the port are the dev ones. Same code, different file — this is the whole trick of environments in Terraform. Try prod the same way:

```bash
terraform apply -auto-approve -var-file="prod.tfvars"
cat /tmp/clouddevs-terraform/welcome.txt
```

### 3. The command line beats the file

```bash
terraform plan -var-file="prod.tfvars" -var 'greeting="Hello from the command line!"'
```

The plan shows the command-line greeting, even though `prod.tfvars` says otherwise. `-var` wins over `-var-file`. (And the same quoting rule as Lab 1: spaces need double quotes inside the argument.)

### 4. Environment variables

```bash
TF_VAR_port=8002 terraform plan
```

`TF_VAR_port` sets the `port` variable. This is how CI systems pass values in — no files involved. But note the order: it beats the default, and loses to `terraform.tfvars`, `-var-file` and `-var`. (That is why this example uses `port`, which `terraform.tfvars` does not set — if you tried it with `greeting`, the `terraform.tfvars` value would win and you would see nothing change.)

### 5. A sensitive value — and what it hides

```bash
terraform plan -var 'api_token="top-secret-token"'
```

Look at the plan: where the token would appear, Terraform prints `(sensitive value)`. It never shows the token itself. Now try to print it:

```bash
terraform output
```

There is no output for the token — sensitive values are kept out of outputs unless an output is also marked sensitive, and even then the value is hidden on screen. Apply with the token set, then look at the state:

```bash
terraform apply -auto-approve -var 'api_token="top-secret-token"'
grep -o "top-secret-token" terraform.tfstate | head -1
```

There it is — in plain text, inside `terraform.tfstate`. **Sensitive hides a value from the screen, not from the state.** Anyone who can read the state file can read the secret. That is why state files belong in `.gitignore` (check `../../.gitignore`) and why Lab 4 stores remote state encrypted in S3.

### 6. Validation — wrong values are refused

```bash
terraform plan -var 'port=99999'
terraform plan -var 'environment="testing"'
```

Both are refused before any plan is made: the port must be 1–65535, and the environment must be one of `dev`, `staging`, `prod`. Validation rules in `variables.tf` catch typos at the door instead of halfway through creating cloud resources.

## Tidy up

```bash
terraform destroy -auto-approve
```

## What you just learned

- Values come from defaults, `TF_VAR_` environment variables, `terraform.tfvars`, `*.auto.tfvars`, `-var-file`, and `-var` — in that order, later wins.
- `-var-file` is how one set of code serves several environments.
- `sensitive = true` hides a value from plans and outputs — but it is still in the state file in plain text, so state needs protecting (Lab 4).
- `validation` blocks refuse bad values before anything is created.
- Types matter: `port` is a `number`, so `port = "8000"` (a string) would be refused — Terraform checks the type, not just the value.
