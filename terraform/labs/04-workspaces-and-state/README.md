# Lab 4 — Workspaces and state: one setup, three environments

**Goal:** run the same files as three separate environments with **workspaces**, understand the **state** file Terraform keeps, and set up **remote state** in S3 with a lock — the way teams do it.

**Time:** about 30 minutes.

## The big idea, in plain words

So far every lab had one state: one `terraform.tfstate` file, one set of things. But real setups have several environments — dev, staging, prod — all from the same files. **Workspaces** are how Terraform does that: one folder of files, several named workspaces, each with its own state. Switch workspace, and Terraform manages a different set of things.

- `terraform workspace list` — which workspaces exist. There is always a `default` one to start with.
- `terraform workspace new staging` — make a workspace called `staging`.
- `terraform workspace select prod` — switch to it. Every command after that (`plan`, `apply`, `destroy`) works on prod's state only.
- Inside your files, `terraform.workspace` is the current workspace's name — so a file can say "write to the folder named after this workspace" and each environment gets its own file, automatically.

The **state** is the notebook that makes all of this work. After every run, Terraform writes down what it created — resource addresses, IDs, settings — in `terraform.tfstate`. The next run reads the notebook first, compares it with your files, and works out what changed. Three rules about state:

1. **Never edit it by hand.** Use `terraform state list`, `terraform state show`, `terraform state mv` (rename a thing) and `terraform state rm` (forget a thing, without deleting it in real life).
2. **Never commit it.** It holds IDs, settings, and — from Lab 2 — secrets in plain text. It is in `.gitignore` for a reason.
3. **Do not lose it.** If the state is gone, Terraform thinks nothing exists — and the next apply will try to create everything a second time. Back it up, or better: keep it remote.

That third rule is what the **backend** is for. The default backend is **local state**: the file sits next to your code. A team uses **remote state** instead: the notebook lives in an S3 bucket, and a DynamoDB table acts as a **lock** — when one person runs `apply`, Terraform locks the state, and anyone else who tries gets told to wait. No lock, no safety: two applies at once can corrupt the notebook.

## What is in this folder?

- `main.tf` — a `random_pet` name and a welcome file, both named after the current workspace.
- `backend.tf` — the backend block. Right now it is the local backend, written out explicitly so you can see it.
- `backend-s3.tf.example` — the same backend block, but for S3 + DynamoDB remote state. It is an `.example` file, not a `.tf` file, so Terraform ignores it until you put it in place — the README below shows how.
- `variables.tf` / `outputs.tf` — the greeting, the output folder, and the outputs.

## Do it — part 1: workspaces

Run everything from inside this lab's folder:

```bash
cd terraform/labs/04-workspaces-and-state
terraform init
```

### 1. The default workspace

```bash
terraform workspace list
terraform workspace show
terraform apply -auto-approve
cat /tmp/clouddevs-terraform/default-welcome.txt
```

You are in the `default` workspace, so the file is called `default-welcome.txt` and the pet name is in the state. Now look at the state itself:

```bash
ls terraform.tfstate*
terraform state list
terraform state show random_pet.name
```

`terraform.tfstate` is the notebook. `terraform state list` shows the two things in it. `terraform state show` prints one thing in full — including the pet name Terraform generated.

### 2. A second workspace — same files, separate things

```bash
terraform workspace new staging
terraform apply -auto-approve
cat /tmp/clouddevs-terraform/staging-welcome.txt
ls terraform.tfstate.d/
```

A new workspace got its own state file, in `terraform.tfstate.d/staging/terraform.tfstate`. The default workspace's state is untouched, and its file (`default-welcome.txt`) is still there. Two environments, one folder of files.

### 3. Switch back and forth

```bash
terraform workspace select default
terraform plan
```

The plan says nothing to do — the default workspace is already applied. Now staging:

```bash
terraform workspace select staging
terraform plan
```

Also nothing to do. Each workspace only sees its own state. And a third one is one command away:

```bash
terraform workspace new prod
terraform apply -auto-approve
cat /tmp/clouddevs-terraform/prod-welcome.txt
```

### 4. State surgery — move and forget (carefully)

```bash
terraform state list
terraform state mv random_pet.name random_pet.app_name
terraform state list
terraform state mv random_pet.app_name random_pet.name
```

`state mv` renames a thing in the notebook — Terraform now tracks it under the new name, and nothing in real life changes. It is how you fix a rename without destroying and re-creating the thing. And `state rm` forgets a thing entirely (it stays alive in real life, Terraform just stops managing it). Try it on the `null_resource` — then `terraform plan` will offer to create it again, because as far as Terraform knows, it no longer exists:

```bash
terraform state rm null_resource.announce
terraform plan
terraform apply -auto-approve
```

## Do it — part 2: remote state in S3 (read this, then do it when you have AWS)

Local state is fine for learning. A team needs remote state, and the shape of it is in `backend-s3.tf.example`. Read it now:

```bash
cat backend-s3.tf.example
```

It says: keep the state in an S3 bucket, encrypt it, and lock it with a DynamoDB table. To use it for real:

```bash
# 1. Create the bucket and the lock table first (one-off, by hand or with
#    a tiny bootstrap Terraform setup — never with the same backend):
aws s3api create-bucket --bucket my-terraform-state --region ap-northeast-1 \
  --create-bucket-configuration LocationConstraint=ap-northeast-1
aws s3api put-bucket-versioning --bucket my-terraform-state \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket my-terraform-state \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws dynamodb create-table --table-name terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST --region ap-northeast-1

# 2. Swap the backend in: replace backend.tf with the example, filling in
#    your bucket name, then move the state over:
cp backend-s3.tf.example backend.tf
terraform init -migrate-state
```

`terraform init -migrate-state` asks whether to copy the local state into the bucket — say yes, and from then on every run reads and writes the state in S3, with the DynamoDB lock stopping two applies at once. Versioning on the bucket means you can also roll the state back if something goes wrong. And because the state is encrypted at rest, the secrets Lab 2 warned about are protected — though the right answer is still to keep secrets out of the state where you can.

## Tidy up

```bash
terraform workspace select staging
terraform destroy -auto-approve
terraform workspace select prod
terraform destroy -auto-approve
terraform workspace select default
terraform destroy -auto-approve
terraform workspace delete staging
terraform workspace delete prod
rm -rf /tmp/clouddevs-terraform
```

A workspace can only be deleted when it is empty and you are not standing in it — that is why the tidy-up destroys each one first, then deletes them from `default`.

## What you just learned

- A **workspace** is a named copy of the same setup, with its own state. `terraform.workspace` gives you the name inside your files.
- The **state** (`terraform.tfstate`) is Terraform's notebook: what exists, and what it looks like. Never edit it by hand, never commit it, never lose it.
- `terraform state list/show/mv/rm` are the safe ways to look at and fix the state.
- The **backend** decides where the state lives: **local** (a file, fine for learning) or **remote** (S3 + DynamoDB, encrypted, versioned, locked — the way teams do it).
- `terraform init -migrate-state` moves the state when you change backends.
