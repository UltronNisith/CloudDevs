# Lab 4 — Nested stacks and change sets: big setups, safe updates

**Goal:** split a setup into **nested stacks**, preview an update with a **change set** before doing it, and find **drift** — when someone changed something by hand.

**Time:** about 30 minutes.

## The big idea, in plain words

Lab 3 split a setup across two stacks. **Nested stacks** do the same thing inside one stack: a parent template calls child templates, each doing one job — network, app, database. It is the CloudFormation version of Terraform modules, with one difference: the child templates must live in S3 first, because the parent refers to them by URL.

- A nested stack is a resource of type `AWS::CloudFormation::Stack`, with a `TemplateURL` (where the child template lives in S3) and `Parameters` (the values to pass into it).
- The parent reads a child's outputs with `Fn::GetAtt [ChildStack, Outputs.BucketName]` — the same idea as a module output, one level up.
- Updating a nested stack means updating the child template in S3, then updating the parent. AWS works out which children changed.

A **change set** is the dry run for an update. Before you change a stack, you make a change set and read it: exactly what will be added, changed, replaced, or deleted — and *how* it will change. It is CloudFormation's version of `terraform plan`, and it runs on AWS, so it knows things a local check cannot (like whether a change forces a resource to be replaced).

- `create-change-set` — build the preview. It does not change anything.
- `describe-change-set` — read the preview. Look for `Replacement: True` — that resource will be deleted and re-created, and its data goes with it unless the template protects it.
- `execute-change-set` — do what the preview said. Or delete the change set and walk away.

**Drift** is the difference between what the template says and what actually exists, after someone changed something by hand in the console. `detect-stack-drift` asks AWS to compare the two, and `describe-stack-drift-detection-status` shows the result: which resources drifted, and which properties changed. Drift is why teams say "the template is the truth, the console is read-only".

## What is in this folder?

- `parent.yaml` — the parent template: two nested stacks (app bucket, logs bucket), a parameter for the S3 bucket holding the child templates, and outputs passed through from the children.
- `child-app.yaml` — the app bucket, as a child template.
- `child-logs.yaml` — the logs bucket, as a child template.

## Do it

Run everything from inside this lab's folder:

```bash
cd cloudformation/labs/04-nested-stacks-and-change-sets
cfn-lint parent.yaml
cfn-lint child-app.yaml
cfn-lint child-logs.yaml
```

### 1. Put the child templates in S3

The parent refers to the children by URL, so they must be in S3 before the parent can use them:

```bash
aws s3 mb s3://clouddevs-cfn-templates --region ap-northeast-1
aws s3 cp child-app.yaml s3://clouddevs-cfn-templates/child-app.yaml
aws s3 cp child-logs.yaml s3://clouddevs-cfn-templates/child-logs.yaml
```

Use your own bucket name if `clouddevs-cfn-templates` is taken — bucket names are unique across all of AWS — and pass it as the `TemplateBucket` parameter in the next step.

### 2. Deploy the parent — three stacks, one command

```bash
aws cloudformation deploy \
  --stack-name clouddevs-nested \
  --template-file parent.yaml \
  --parameter-overrides TemplateBucket=clouddevs-cfn-templates
aws cloudformation list-stacks --stack-status-filter CREATE_COMPLETE --query 'StackSummaries[?contains(StackName, `clouddevs-nested`)].StackName'
```

One command created three stacks: the parent and two nested children. The parent's outputs show the buckets, passed through from the children with `Fn::GetAtt`.

### 3. Preview an update with a change set

Change one thing in `child-app.yaml` — for example, add a tag — upload it again, then preview:

```bash
aws s3 cp child-app.yaml s3://clouddevs-cfn-templates/child-app.yaml
aws cloudformation create-change-set \
  --stack-name clouddevs-nested \
  --change-set-name preview \
  --template-body file://parent.yaml \
  --parameters ParameterKey=TemplateBucket,ParameterValue=clouddevs-cfn-templates
aws cloudformation describe-change-set \
  --stack-name clouddevs-nested \
  --change-set-name preview \
  --query 'Changes[].{Resource:ResourceChange.LogicalResourceId,Action:ResourceChange.Action,Replacement:ResourceChange.Replacement}'
```

Read the preview before doing anything: which resources change, and whether any are replaced (`Replacement: True` means delete-and-recreate). If it looks right, run it:

```bash
aws cloudformation execute-change-set \
  --stack-name clouddevs-nested \
  --change-set-name preview
aws cloudformation wait stack-update-complete --stack-name clouddevs-nested
```

If it looks wrong, delete the change set and walk away — nothing changed:

```bash
aws cloudformation delete-change-set \
  --stack-name clouddevs-nested \
  --change-set-name preview
```

(`aws cloudformation deploy` does all of this in one step — it makes a change set, shows you the summary, and executes it. The manual form here shows you the moving parts.)

### 4. Find drift — change something by hand, then catch it

```bash
aws s3api put-bucket-versioning --bucket $(aws cloudformation describe-stacks --stack-name clouddevs-nested --query 'Stacks[0].Outputs[?OutputKey==`AppBucketName`].OutputValue' --output text) --versioning-configuration Status=Suspended
aws cloudformation detect-stack-drift --stack-name clouddevs-nested
aws cloudformation describe-stack-drift-detection-status --stack-id $(aws cloudformation describe-stacks --stack-name clouddevs-nested --query 'Stacks[0].StackId' --output text) --query '{Status:DetectionStatus,Drifted:StackDriftStatus}'
```

The status says the stack drifted — versioning is `Suspended` in real life, `Enabled` in the template. Fix it by updating the stack (AWS puts it back to the template's values), or accept the drift by changing the template. Either way, the template and reality agree again.

### 5. Delete everything

```bash
aws cloudformation delete-stack --stack-name clouddevs-nested
aws cloudformation wait stack-delete-complete --stack-name clouddevs-nested
aws s3 rm s3://clouddevs-cfn-templates --recursive
aws s3 rb s3://clouddevs-cfn-templates
```

Deleting the parent deletes the nested stacks too — that is the point of nesting. The S3 bucket holding the templates is not part of any stack, so it is removed by hand.

## What you just learned

- A **nested stack** is a `AWS::CloudFormation::Stack` resource: a child template in S3, called by URL, with parameters passed in and outputs read back with `Fn::GetAtt`.
- A **change set** previews an update before it happens — what changes, and whether anything is replaced. Read it before you execute it.
- **Drift** is the template and reality disagreeing after a hand change; `detect-stack-drift` finds it, and updating the stack fixes it.
- Deleting a parent deletes its nested stacks. The S3 bucket holding the templates is separate, and is cleaned up by hand.
