# Lab 5 — A real web stack: server, security group, bucket and role

**Goal:** put Labs 1–4 together into a real stack — a web server you can open in a browser, with a security group, a storage bucket, and an IAM role — and finish with the honest Terraform comparison.

**Time:** about 30 minutes to read and deploy; the server takes a few minutes to come up.

## The big idea, in plain words

This is the lab the first four were building towards. A real stack is not one clever trick — it is the same few moves, in order:

1. **Parameters** for the things that change (environment, instance size, key pair, who can SSH in).
2. **A security group** — the firewall around the server: port 22 for SSH, port 80 for the web, nothing else.
3. **An IAM role** — the server's identity. The role lets the server talk to AWS (here: Systems Manager, so you can connect to it without opening SSH at all). A role is safer than a key: it is attached, not copied.
4. **The server itself** — an EC2 instance, with `UserData` (a script that runs once, when the server first starts) installing a web server and writing a hello page.
5. **A bucket with `DeletionPolicy: Retain`** — the data survives even if the stack is deleted. That is the point: deleting a stack should never silently delete data you need.

One new parameter type appears here: `AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>`. It reads the newest Ubuntu image ID from Systems Manager at deploy time — so the template never has a hard-coded AMI ID that goes stale, and it works in any region without a mapping table. It is the CloudFormation answer to Terraform's `aws_ami` data source.

## What is in this folder?

- `template.yaml` — the whole stack: parameters, mappings-free AMI lookup, security group, IAM role + instance profile, EC2 instance with UserData, retained S3 bucket, outputs.
- `parameters.json` — example parameters for `create-stack`.

## Do it

Run everything from inside this lab's folder:

```bash
cd cloudformation/labs/05-real-web-stack
cfn-lint template.yaml
```

### 1. Read the template first

```bash
cat template.yaml
```

Notice the dependencies are all references, not ordering: the instance refers to the security group (`!Ref WebSecurityGroup`), the role (`!Ref WebServerInstanceProfile`), and the AMI parameter — so AWS creates them first, in the right order, without you saying so. And notice `DeletionPolicy: Retain` on the bucket: it is the only resource that survives a `delete-stack`.

### 2. Deploy it

```bash
aws cloudformation deploy \
  --stack-name clouddevs-web \
  --template-file template.yaml \
  --parameter-overrides KeyName=my-key-pair \
  --capabilities CAPABILITY_IAM
```

`--capabilities CAPABILITY_IAM` is AWS asking you to confirm: "this template creates IAM things — are you sure?" It is a safety check, and you must say it out loud on the command line. Without it, the deploy is refused.

Wait for the server to finish its first-start script (a couple of minutes), then open it:

```bash
aws cloudformation describe-stacks --stack-name clouddevs-web --query 'Stacks[0].Outputs'
curl $(aws cloudformation describe-stacks --stack-name clouddevs-web --query 'Stacks[0].Outputs[?OutputKey==`WebsiteUrl`].OutputValue' --output text)
```

You should see the hello page, with the environment name in it.

### 3. Update it — change the instance size

```bash
aws cloudformation deploy \
  --stack-name clouddevs-web \
  --template-file template.yaml \
  --parameter-overrides KeyName=my-key-pair InstanceType=t3.small \
  --capabilities CAPABILITY_IAM
```

AWS shows a change set summary first (Lab 4's preview, built into `deploy`), then replaces the instance — changing an instance type forces a replacement, and the summary says so before it happens. Change it back the same way when you are done looking.

### 4. Delete it — and notice what survives

```bash
aws cloudformation delete-stack --stack-name clouddevs-web
aws cloudformation wait stack-delete-complete --stack-name clouddevs-web
aws s3 ls | grep clouddevs-web
```

The server, the security group and the role are gone. The bucket is still there — `DeletionPolicy: Retain` kept it, exactly as designed. Empty it and delete it by hand when you no longer need it:

```bash
aws s3 rb s3://<the-bucket-name> --force
```

A retained bucket left behind is how surprise storage bills happen. Retain protects data; it does not clean up after you.

## Terraform vs CloudFormation — when to pick which

| | Terraform | CloudFormation |
| --- | --- | --- |
| Where it runs | On your computer | Inside AWS |
| Clouds | Any — AWS, Azure, GCP, and more | AWS only |
| State | A file you manage (`terraform.tfstate`), local or in S3 | The stack itself — AWS keeps it, no file to lose |
| Dry run | `terraform plan`, offline | Change sets, on AWS |
| Reuse | Modules (local, Git, Registry) | Nested stacks, Registry modules |
| Drift | `terraform plan` shows it | `detect-stack-drift` |
| Secrets | Variables, data sources, `sensitive` | Parameters (`NoEcho`), Secrets Manager, SSM |
| Best when | You might use another cloud, or you want one tool for everything | Everything you build lives on AWS, and you want AWS's own support |

Neither is "better" — they solve the same problem in different homes. Saha's repo now has both, in the same style, so the comparison is hands-on rather than theoretical: Labs 1–4 of Terraform and Labs 1–5 here build the same ideas, twice, in two languages.

## What you just learned

- A real stack is parameters + security group + IAM role + server + storage, with the dependencies as references.
- `AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>` reads the newest image at deploy time — no hard-coded AMI, no mapping table.
- `--capabilities CAPABILITY_IAM` is the confirmation AWS requires before a template may create IAM things.
- `DeletionPolicy: Retain` (with `UpdateReplacePolicy: Retain`) keeps data alive when its stack is deleted or the bucket would be replaced — and you clean it up by hand afterwards.
- Changing an instance type replaces the instance, and the change set summary says so before it happens.
