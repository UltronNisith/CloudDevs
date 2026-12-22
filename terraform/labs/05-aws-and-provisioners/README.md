# Lab 5 — AWS, providers and provisioners: the real thing

**Goal:** use Terraform against real AWS — a server and a bucket — with a named **profile**, a second **provider** for another region, **local-exec** and **remote-exec** provisioners, and secrets passed in without ever committing them.

**Time:** about 30 minutes to read and validate; longer if you actually apply it.

## The big idea, in plain words

Labs 1–4 managed files on your own computer. This lab manages real cloud things, and four new ideas come with that:

- **Provider** — the plug-in that talks to AWS. The `provider "aws"` block says which region to use and which credentials to use. A provider block can also have an `alias`, which makes a *second* provider of the same kind — same AWS, different region — so one set of files can create things in Tokyo *and* in Oregon.
- **AWS profile** — a named set of credentials in `~/.aws/credentials`, next to `~/.aws/config`. You can have several: `default`, `work`, `personal`. Terraform picks one in this order: the `profile` argument in the provider block, then the `AWS_PROFILE` environment variable, then `default`. Lab 2's precedence idea, again — the closest setting wins.
- **Provisioner** — a command Terraform runs while creating or destroying something. `local-exec` runs a command on *your* computer (write a log line, call a script). `remote-exec` runs commands *on the server* over SSH (install a package, write a file). Two honest warnings: provisioners only run when the resource is created (not on every apply), and they are a last resort — a proper setup script (`user_data` on an EC2 instance, or Ansible) is almost always better, because it can be re-run. Provisioners cannot.
- **Secrets** — the four ways to pass one in, and the one rule: *never commit it*. Lab 2 showed `sensitive = true` hides a value from the screen but not from the state. This lab shows where the value itself should come from.

## What is in this folder?

- `providers.tf` — the AWS provider (region + profile from variables) and a second provider with `alias = "us_west"` for `us-west-2`.
- `main.tf` — a data source for the newest Ubuntu image, an S3 bucket in Tokyo, the same bucket again in Oregon through the aliased provider, an EC2 instance with `remote-exec` and `local-exec` provisioners, and a `null_resource` that announces the deployment with `local-exec`.
- `variables.tf` — region, profile, instance type, key pair name, SSH key path, environment, and a sensitive `db_password`.
- `terraform.tfvars.example` — example values, including where a secret would go. Copy it to `terraform.tfvars` and fill it in — `terraform.tfvars` is in `.gitignore`, the example is not.
- `secrets.tf.example` — reading a secret from AWS Secrets Manager and from SSM Parameter Store, instead of typing it anywhere at all.
- `outputs.tf` — the instance's public IP and the bucket names.

## Before you start — the AWS profile

Terraform finds AWS credentials in this order: the `profile` argument, `AWS_PROFILE`, then `default`. Set one up once:

```bash
# 1. Create a profile (asks for the key, the secret, the region):
aws configure --profile my-aws-profile

# 2. Check it works:
aws sts get-caller-identity --profile my-aws-profile

# 3. Tell this lab to use it — any of these three ways:
#    a) in terraform.tfvars:   aws_profile = "my-aws-profile"
#    b) on the command line:   terraform plan -var 'aws_profile="my-aws-profile"'
#    c) environment variable:  AWS_PROFILE=my-aws-profile terraform plan
```

If you leave `aws_profile` empty, Terraform uses the default credential chain — environment variables `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`, then the `default` profile, then the machine's IAM role. That chain is also how CI systems authenticate: no profile, just environment variables.

## Do it

Run everything from inside this lab's folder:

```bash
cd terraform/labs/05-aws-and-provisioners
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars: set aws_profile, key_name, and your SSH key path
```

### 1. Validate — no AWS needed

```bash
terraform init
terraform fmt -check
terraform validate
```

`validate` checks the files are correct without calling AWS at all. It passes with no credentials, no account, no cost. This is the check the test script runs.

### 2. Plan — needs credentials, creates nothing

```bash
terraform plan
```

A plan *does* call AWS (it reads the Ubuntu image data source and checks the bucket names), so it needs your profile set up — but it creates nothing and costs nothing. Read the plan: one EC2 instance (`t2.micro`), two S3 buckets, and the provisioners listed on the instance.

### 3. Apply — this creates real things, and costs a little

```bash
terraform apply
```

What it creates, and what it costs while it exists (roughly, in `ap-northeast-1`): one `t2.micro` EC2 instance (free-tier eligible if your account is new, otherwise a few cents an hour) and two S3 buckets (a few cents a month, plus almost nothing for an empty bucket). The provisioners run during creation: `remote-exec` writes a hello file on the server and updates its packages, `local-exec` writes a line to `deploy.log` on your computer.

When it finishes, check the outputs:

```bash
terraform output
cat deploy.log
ssh -i ~/.ssh/id_ed25519 ubuntu@$(terraform output -raw instance_public_ip) 'cat /tmp/hello.txt'
```

### 4. Destroy it — do not leave it running

```bash
terraform destroy
```

Type `yes`. The instance and both buckets are deleted. Check the bill later — a `t2.micro` left running for a day is small, but a forgotten one is how surprise bills happen. `terraform destroy` is the habit that prevents them.

## Secrets — four ways in, one rule

The rule first: **never commit a secret.** Not in a `.tf` file, not in a `.tfvars` file, not in the state. The `.gitignore` in this repo blocks `*.tfvars` (except the examples) and all state files for exactly this reason.

The four ways to pass a secret in:

1. **Command line** — `terraform apply -var 'db_password="hunter2"'`. Quick, but the value sits in your shell history. Fine for a lab, bad habit for real use.
2. **Environment variable** — `TF_VAR_db_password="hunter2" terraform apply`. Same value, no file, and the standard way CI systems do it.
3. **A `.tfvars` file that is never committed** — copy `terraform.tfvars.example` to `terraform.tfvars`, fill in the secret, and let `.gitignore` keep it out of the repo. This is the usual way for a person working alone.
4. **Read it from AWS itself** — the best way for a team. The secret lives in Secrets Manager or SSM Parameter Store, and Terraform reads it at run time with a data source (`secrets.tf.example` shows both). The secret is never on your computer, never in a file, and never in the repo — only its *name* is in the code. Combined with `sensitive = true` on the variable, it never appears on screen either.

And remember Lab 2's warning: a sensitive value is still stored in the state file in plain text. With remote state (Lab 4), the state is encrypted in S3 — which is one more reason to use remote state for anything real.

## What you just learned

- A **provider** block configures one cloud connection (region, profile); an `alias` makes a second one, so the same files can work in two regions.
- An **AWS profile** is a named credential set; Terraform picks it from the provider block, then `AWS_PROFILE`, then `default`.
- **local-exec** runs a command on your computer; **remote-exec** runs commands on the server over SSH. Both run only when the resource is created, and both are a last resort — prefer `user_data` or Ansible for real setup.
- Secrets come in four ways — `-var`, `TF_VAR_`, a gitignored `.tfvars` file, or a data source reading Secrets Manager / SSM — and the rule is always the same: never commit them.
- `terraform validate` checks your files with no AWS account; `terraform plan` needs credentials but creates nothing; `terraform destroy` is the habit that keeps the bill at zero.
