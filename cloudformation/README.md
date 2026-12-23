# CloudFormation — hands-on

## CloudFormation in one sentence

CloudFormation is AWS's own way to write down your cloud setup as code. You describe what you want — servers, networks, databases — in a template file, and AWS creates it all for you, in the right order.

It is the AWS-native cousin of Terraform: same idea ("infrastructure as code"), AWS's own tool, and it works best when everything you build lives on AWS.

## The big picture, in plain words

A few words keep coming up. Here they are, once, in plain English:

- **Template** — the file that describes what you want. Usually YAML (readable, like the examples here) or JSON (the same thing, with more brackets). A template has sections: `Parameters`, `Mappings`, `Conditions`, `Resources`, `Outputs`.
- **Stack** — one deployed copy of a template. You give it a name (`clouddevs-first`), AWS creates everything in the template, and the stack is the record of it. Same template, different stack name, different set of things — like Terraform workspaces, but AWS-side.
- **Resource** — one thing in the template: a bucket (`AWS::S3::Bucket`), a server (`AWS::EC2::Instance`), a security group. Each has a **logical name** you choose (`AppBucket`) and a **type** AWS understands (`AWS::S3::Bucket`).
- **Parameter** — a value you fill in when you deploy: the environment name, the instance size. Parameters have types, defaults, and rules (`AllowedValues`), so a typo is refused before anything is created — like Terraform variables with validation.
- **Mapping** — a lookup table inside the template: "in this region, use that image" or "in prod, keep data for 90 days". `Fn::FindInMap` reads it. Mappings keep region- and environment-specific values out of the resources themselves.
- **Condition** — a yes/no question answered at deploy time: "is this prod?" A resource with a `Condition` is only created when the answer is yes — like an `if` for your infrastructure.
- **Intrinsic function** — a small built-in helper, always written `Fn::...` or as a short tag (`!Ref`, `!Sub`, `!GetAtt`): `Ref` gives you a resource's name or ID, `GetAtt` reads one of its details (an ARN, an address), `Sub` fills values into a piece of text, `Join` glues pieces together, `FindInMap` reads a mapping, `If` picks one of two values.
- **Output** — a value the stack prints when it finishes: the bucket's name, the server's address. Outputs can also be **exported**, so another stack can import them — Lab 3.
- **Change set** — a dry run, AWS-side. Before you update a stack, you make a change set and read it: exactly what will be added, changed, replaced, or deleted. It is CloudFormation's version of `terraform plan` — Lab 4.
- **Nested stack** — a stack inside a stack. A big setup is split into small templates (network, app, database), and a parent template calls them. Like Terraform modules — Lab 4.
- **Drift** — the difference between what the template says and what actually exists, after someone changed something by hand in the console. `detect-stack-drift` finds it — Lab 4.
- **DeletionPolicy** — what happens to a thing when its stack is deleted: `Delete` (the default — it goes away), `Retain` (it stays, orphaned but alive — for data you must not lose), or `Snapshot` (take a backup first, for databases).

## How it connects to the rest of CloudDevs

- Terraform creates cloud things from your computer, on any cloud. **CloudFormation creates them from inside AWS**, on AWS only. Same idea, different home.
- The classic comparison: Terraform is cloud-neutral, has workspaces and a state file you manage, and plans offline. CloudFormation is AWS-only, keeps its own state (the stack *is* the state — there is no file to lose), and its change sets run on AWS. If everything you build lives on AWS, CloudFormation is the tool AWS itself supports best; if you might use another cloud one day, Terraform travels better. Lab 5's README has the full comparison table.
- Ansible still sets up the machines after either tool creates them. Terraform makes the servers; CloudFormation makes the servers; Ansible configures them.

## The labs

Do them in order. Each one is 15–30 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — First stack](labs/01-first-stack/README.md) | Write a template, deploy a stack, look at it, and delete it |
| [02 — Parameters, mappings and conditions](labs/02-parameters-mappings-conditions/README.md) | Parameters with rules, lookup tables, and creating things only in prod |
| [03 — Functions and outputs](labs/03-functions-and-outputs/README.md) | `Ref`, `Sub`, `Join`, `GetAtt`, and sharing values between stacks with exports |
| [04 — Nested stacks and change sets](labs/04-nested-stacks-and-change-sets/README.md) | Split a setup into nested stacks, preview updates with change sets, and find drift |
| [05 — A real web stack](labs/05-real-web-stack/README.md) | Put it all together: a server, a security group, a bucket and a role, with parameters and a retained bucket |

## What you need

- An AWS account and the AWS CLI, for deploying. Labs 1–5 can all be **checked** without AWS (see Testing below), but creating a stack needs an AWS account — and costs a small amount while the stack exists, so every lab ends with `delete-stack`.
- A named profile, the same way as Terraform Lab 5: `aws configure --profile my-aws-profile`, then add `--profile my-aws-profile` to the commands, or set `AWS_PROFILE=my-aws-profile`.
- `cfn-lint` for checking templates offline (installed with pip — see Testing).

## How to deploy a lab

Each lab is its own folder. The short way to deploy any template:

```bash
cd cloudformation/labs/01-first-stack
aws cloudformation deploy \
  --stack-name clouddevs-first \
  --template-file template.yaml
```

`deploy` creates the stack if it does not exist, and updates it if it does — one command for both. To remove everything it made:

```bash
aws cloudformation delete-stack --stack-name clouddevs-first
aws cloudformation wait stack-delete-complete --stack-name clouddevs-first
```

## The commands you will use most

```bash
aws cloudformation deploy --stack-name NAME --template-file template.yaml   # create or update a stack
aws cloudformation deploy --stack-name NAME --template-file template.yaml --parameter-overrides Environment=prod   # with parameters
aws cloudformation describe-stacks --stack-name NAME                         # what is in this stack?
aws cloudformation describe-stack-events --stack-name NAME                   # what happened, step by step
aws cloudformation list-stacks --stack-status-filter CREATE_COMPLETE         # which stacks exist?
aws cloudformation get-template-summary --stack-name NAME                    # parameters, outputs, resources at a glance
aws cloudformation create-change-set --stack-name NAME --change-set-name preview --template-body file://template.yaml   # dry run
aws cloudformation describe-change-set --stack-name NAME --change-set-name preview   # read the dry run
aws cloudformation execute-change-set --stack-name NAME --change-set-name preview     # do what the dry run said
aws cloudformation delete-stack --stack-name NAME                            # remove everything the stack made
aws cloudformation validate-template --template-body file://template.yaml    # check a template (needs AWS)
cfn-lint template.yaml                                                       # check a template (offline, no AWS)
```

## After CloudFormation

That is the last of the original seven folders. What is left is `linux/` and `windows-powershell/` — the commands and habits for working on the servers themselves, which every other folder in this repo assumes you know.

## Testing

See `TESTING.md` for what the test script at `scripts/test-on-linux-server.sh` checks. The templates were checked end-to-end in Teddy's VM with cfn-lint 1.64.0 — every template lints clean, including the intrinsic functions and the nested-stack references. Deploying a stack needs an AWS account, so no stack was actually created here; the full test on your Linux server still waits for server access, and the script is ready for it.
