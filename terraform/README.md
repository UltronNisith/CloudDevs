# Terraform — hands-on

## Terraform in one sentence

Terraform lets you write down your cloud setup — servers, networks, databases — as code, in a file. Then one command creates all of it, exactly as written. Run it again, and it changes only what changed.

Think of it like a shopping list for the cloud: instead of clicking around a console and hoping you remember what you made, the list *is* the setup, and anyone can re-create it from the list.

## The big picture, in plain words

A few words keep coming up. Here they are, once, in plain English:

- **Provider** — a plug-in that talks to one cloud or service: AWS, Azure, Google Cloud, even GitHub or Docker. You say which providers you use in a `terraform` block, and Terraform downloads them when you run `terraform init`.
- **Resource** — one thing Terraform manages: a server (`aws_instance`), a storage bucket (`aws_s3_bucket`), a file on your own computer (`local_file`). You describe what you want in a `resource` block, and Terraform makes it real — or changes it, or deletes it, to match.
- **Data source** — a read-only lookup: "find me the newest Ubuntu image" (`data "aws_ami"`). Terraform asks the provider and uses the answer, without creating anything.
- **Variable** — a named value you fill in from outside the code: `variable "greeting"`. The value can come from a file, the command line, or an environment variable — Lab 2 shows every way, and which one wins.
- **Output** — a value Terraform prints after it runs, so you can see it or hand it to another tool: the server's address, the bucket's name.
- **State** — Terraform's notebook. After every run it writes down what it created, in a file called `terraform.tfstate` (or in a remote store — Lab 4). That notebook is how Terraform knows what already exists, so the next run only changes what changed. Never edit it by hand.
- **Backend** — where the state notebook lives. The default is a file on your own computer (**local state**). A team uses **remote state** instead — an S3 bucket, with a DynamoDB table as a lock so two people cannot change things at the same time (Lab 4).
- **Workspace** — a named copy of the same setup. One set of files, three workspaces — `dev`, `staging`, `prod` — and each gets its own state, so the same code creates three separate environments (Lab 4).
- **Module** — a tidy folder of Terraform files that does one job, reusable like an Ansible role: you call it with inputs and it gives you outputs back (Lab 3).
- **Provisioner** — a command Terraform runs on a machine while creating or destroying something: `local-exec` runs a command on *your* computer, `remote-exec` runs commands *on the server* over SSH (Lab 5). Provisioners are a last resort — a proper setup script is usually better — but sometimes they are exactly what you need.
- **Plan** — a dry run. `terraform plan` shows what *would* change, without changing anything. `terraform apply` does it for real. `terraform destroy` removes everything Terraform made.

## How it connects to the rest of CloudDevs

- Docker packs an app into a box. Kubernetes runs lots of boxes. Helm installs apps on Kubernetes. Ansible sets up the machines. **Terraform creates the machines** (and the networks, buckets and databases around them) in the first place.
- The classic pair is Terraform + Ansible: Terraform says "make me three servers", Ansible says "now set each one up exactly like this". Terraform creates; Ansible configures.
- Labs 1–4 need no cloud account at all — they manage files on your own computer, so you can learn the whole workflow for free. Lab 5 is the AWS part: it is written and checked, but actually creating a server needs an AWS account and costs a small amount while it runs.

## The labs

Do them in order. Each one is 15–30 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — First setup](labs/01-first-setup/README.md) | `init`, `plan`, `apply`, `destroy` — create a file with Terraform, change it, and tear it down |
| [02 — Variables and inputs](labs/02-variables-and-inputs/README.md) | Every way to pass a value in — `.tfvars` files, `-var`, `-var-file`, `TF_VAR_` environment variables — and which one wins; plus sensitive values |
| [03 — Modules](labs/03-modules/README.md) | Build a reusable module and call it twice with different inputs, like an Ansible role |
| [04 — Workspaces and state](labs/04-workspaces-and-state/README.md) | Local state, workspaces for dev/staging/prod, and remote state in S3 with a DynamoDB lock |
| [05 — AWS, providers and provisioners](labs/05-aws-and-provisioners/README.md) | The AWS provider with a profile, a second provider for another region, `local-exec` and `remote-exec`, and how to pass secrets without committing them |

## What you need

- Terraform installed. It is one small program, no server to run:

```bash
# Linux (the usual way)
curl -fsSL https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_linux_amd64.zip -o /tmp/terraform.zip
unzip /tmp/terraform.zip -d ~/terraform-bin
export PATH="$HOME/terraform-bin:$PATH"

# macOS
brew install terraform

# Check it works
terraform version
```

- No cloud account needed for Labs 1–4. Lab 5 needs an AWS account (and an AWS profile — it shows you how) only if you actually apply it.
- The labs write everything under `/tmp/clouddevs-terraform`, so nothing on your real system gets changed — except Lab 5, which creates real AWS resources when you apply it. Its README says exactly what it creates and what it costs.

## How to run a lab

Each lab is its own folder with its own state, so run the commands **from inside that lab's folder**:

```bash
cd terraform/labs/01-first-setup
terraform init
terraform plan
terraform apply
```

`terraform init` downloads the providers that lab needs (the first run needs internet). After that, `plan` and `apply` work the same way every time.

## The commands you will use most

```bash
terraform init                              # download providers, set up the backend
terraform fmt                               # tidy the formatting of your .tf files
terraform validate                          # check the files are correct, without touching anything
terraform plan                              # dry run: what WOULD change
terraform plan -out=tf.plan                 # save the plan, so apply runs exactly that plan
terraform apply                             # make it real (asks first)
terraform apply -auto-approve              # make it real without asking (use with care)
terraform apply tf.plan                     # apply the saved plan, no new questions
terraform destroy                           # remove everything Terraform made
terraform show                              # what does the state say exists right now?
terraform state list                        # list everything in the state
terraform output                            # show the outputs
terraform workspace list                    # which workspaces exist?
terraform workspace new staging             # make a new workspace
terraform workspace select prod             # switch to the prod workspace
```

`terraform plan` is your best friend when learning: it shows what a change would do before it does it — the same habit as Ansible's `--check`.

## A note on names

Two things keep appearing, and they are easy to mix up:

- The **resource type** is the kind of thing — `aws_instance`, `local_file`. It is fixed by the provider.
- The **resource name** is your label for one particular thing — `aws_instance.web`, `local_file.welcome`. It is how you refer to that thing in the rest of your code (`local_file.welcome.filename`).

A resource is always written `type.name`, and its address in the state is the same.

## After Terraform

Next up is CloudFormation (`../cloudformation/`). That is AWS's own way to write down cloud setup as code — the same idea as Terraform, but AWS-only, and the format AWS itself understands.

## Testing

See `TESTING.md` for what the test script at `scripts/test-on-linux-server.sh` checks. Like the Ansible labs, these were actually run end-to-end in Teddy's VM with Terraform 1.9.8 — Labs 1–4 applied, changed, and destroyed for real; Lab 5 was validated, because actually creating AWS servers needs an AWS account. The full test on your Linux server still waits for server access, and the script is ready for it.
