# Lab 1 — First stack: write a template, deploy it, delete it

**Goal:** write your first CloudFormation template — one storage bucket — deploy it as a stack, look at what AWS made, and delete it again. The whole CloudFormation loop in 15 minutes.

**Time:** about 15 minutes.

## The big idea, in plain words

A CloudFormation template is a file that says what you want, and a **stack** is AWS's record of making it real. The loop is:

1. **Write** — describe what you want in a template file. Here: one S3 bucket, with versioning switched on.
2. **Deploy** — `aws cloudformation deploy` hands the template to AWS. AWS creates the things, in the right order, and records them under a stack name you choose.
3. **Look** — `describe-stacks` shows the stack and its outputs; `describe-stack-events` shows every step AWS took.
4. **Delete** — `delete-stack` removes everything the stack made.

A template has sections. This lab uses three:

- `AWSTemplateFormatVersion` — the format version, always `2010-09-09`. It is the first line of every template.
- `Description` — one line saying what the template is for. Future-you will be grateful.
- `Resources` — the things to create. Each resource has a **logical name** you choose (`AppBucket`) and a **Type** AWS understands (`AWS::S3::Bucket`).
- `Outputs` — values the stack prints when it finishes. Here: the bucket's name and its ARN.

Two things to notice in the template:

- The bucket has **no name** in it. AWS generates one. That is deliberate: bucket names must be unique across all of AWS, so letting AWS name it means this lab works for everyone, first time, with no naming clash.
- `!Ref AppBucket` in the outputs means "the bucket's name". `!GetAtt AppBucket.Arn` means "the bucket's ARN, read from the thing itself". These are **intrinsic functions** — small built-in helpers, written with a `!` tag. Lab 3 goes through all of them.

## What is in this folder?

- `template.yaml` — the template: one versioned S3 bucket, two outputs.

## Do it

Run everything from inside this lab's folder:

```bash
cd cloudformation/labs/01-first-stack
```

### 1. Read the template first

```bash
cat template.yaml
```

Every line should make sense after the sections above. The `Tags` are labels on the bucket — `Name` and `Environment` — so you can find it later in the console and in the bill.

### 2. Check it — without AWS

```bash
cfn-lint template.yaml
```

`cfn-lint` is the offline checker: it reads the template and reports mistakes — wrong types, missing required settings, functions used wrongly. No output means no problems. (There is also `aws cloudformation validate-template`, but that one needs AWS credentials and only checks the shape, not the details — `cfn-lint` is the better check, and it works offline.)

### 3. Deploy it

```bash
aws cloudformation deploy \
  --stack-name clouddevs-first \
  --template-file template.yaml
```

`deploy` creates the stack if it does not exist, and updates it if it does — one command for both jobs. Watch it work:

```bash
aws cloudformation describe-stacks --stack-name clouddevs-first
aws cloudformation describe-stack-events --stack-name clouddevs-first --query 'StackEvents[0:5].[LogicalResourceId,ResourceStatus,ResourceType]' --output table
```

The events show each step: the bucket being created, then the stack finishing. The outputs show the generated bucket name and ARN.

### 4. Deploy it again — nothing should change

```bash
aws cloudformation deploy \
  --stack-name clouddevs-first \
  --template-file template.yaml
```

AWS answers "No changes to deploy" (or, with `create-stack`, an error saying the stack already exists — one more reason to use `deploy`). Same template, same stack, nothing left to do — the same idempotency idea as Terraform's second plan and Ansible's second run.

### 5. Delete it

```bash
aws cloudformation delete-stack --stack-name clouddevs-first
aws cloudformation wait stack-delete-complete --stack-name clouddevs-first
aws cloudformation list-stacks --stack-status-filter DELETE_COMPLETE --query 'StackSummaries[?StackName==`clouddevs-first`].StackStatus'
```

The bucket is deleted with the stack — that is the default `DeletionPolicy`. Lab 5 shows how to keep a bucket alive when its stack is deleted, for data you must not lose.

## What you just learned

- A **template** describes what you want; a **stack** is AWS's record of making it real, under a name you choose.
- The loop: **write → `deploy` → `describe` → `delete-stack`**.
- A resource has a **logical name** (`AppBucket`) and a **Type** (`AWS::S3::Bucket`); `!Ref` gives its name, `!GetAtt` reads its details.
- `cfn-lint` checks a template offline; `aws cloudformation validate-template` checks it on AWS.
- Deploying the same template twice changes nothing.
