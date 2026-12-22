# Testing the Terraform labs on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash terraform/scripts/test-on-linux-server.sh
```

## What it checks

1. **Prerequisites** — `terraform` is installed.
2. **Lab 1** — `init`, `fmt`, `validate`, `plan` and `apply` create the welcome file; a second apply changes nothing; `-var` changes only the file; `destroy` removes it.
3. **Lab 2** — `terraform.tfvars` beats the defaults; `-var-file` switches dev and prod; `-var` beats `-var-file`; `TF_VAR_` sets a value from the environment; a sensitive token shows as `(sensitive value)` in the plan but is in the state file; bad values (`port=99999`, `environment="testing"`) are refused.
4. **Lab 3** — the module creates both the dev and the prod copies; changing only the dev greeting changes only the dev file.
5. **Lab 4** — the `default`, `staging` and `prod` workspaces each get their own welcome file and their own state; `state mv` renames a resource; `state rm` forgets one and the next plan offers to create it again; all three workspaces are destroyed and deleted.
6. **Lab 5** — `init`, `fmt` and `validate` pass. It does **not** plan or apply: a plan calls AWS, so it needs an AWS account and profile, and an apply creates real resources that cost money. Validate is the check that runs without AWS.

## What it needs

- A Linux server with Terraform installed (see the Terraform README for install commands).
- Internet access, to download the providers on first `init` (`local`, `null`, `random`, and `aws` for Lab 5).
- No sudo, no cloud account, no second machine for Labs 1–4: they only write under `/tmp/clouddevs-terraform`.
- An AWS account and profile only for Lab 5's plan and apply, which the script does not run.

## What it does not do

- It does not install software. If `terraform` is missing, it says so and stops — install it with the commands in the Terraform README first.
- It only touches `/tmp/clouddevs-terraform` and the state files inside each lab folder, and it cleans all of them up at the end (including the downloaded providers, so each folder is left as it was).

## Status

The labs were run end-to-end in Teddy's VM with Terraform 1.9.8: Labs 1–4 applied, changed, and destroyed for real, and Lab 5 passed `validate`. The full test on Saha's Linux server still waits for his server access — the script is ready and waiting for it.
