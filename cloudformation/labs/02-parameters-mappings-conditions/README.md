# Lab 2 — Parameters, mappings and conditions: one template, many uses

**Goal:** make one template serve dev and prod — parameters with rules, a lookup table for per-environment values, and a resource that only exists in prod.

**Time:** about 20 minutes.

## The big idea, in plain words

Lab 1's template was fixed: same bucket, same settings, every time. Real templates need to change with the situation, and CloudFormation has three tools for that — the same three ideas as Terraform variables, but in AWS's language:

- **Parameters** are the inputs, like Terraform variables. You declare them with a `Type`, a `Default`, and rules: `AllowedValues` (only these answers), `MinLength` / `MaxLength`, `AllowedPattern` (a pattern the answer must match). A bad value is refused before anything is created — the same validation idea as Terraform Lab 2.
- **Mappings** are lookup tables inside the template. `Fn::FindInMap` reads a value by two keys: which table, which row, which column. The classic use is per-region values ("in Tokyo use this image, in Oregon use that one") — here it is per-environment values: how long to keep old versions of files in dev versus prod.
- **Conditions** are yes/no questions answered at deploy time. `IsProd` is true when the `Environment` parameter is `prod`. A resource with `Condition: IsProd` is only created when the answer is yes — like an `if` for your infrastructure. The logs bucket in this lab only exists in prod, because dev does not need a separate logs bucket.

Parameters are passed in three ways, and the later one wins when several are set:

1. The `Default` in the template.
2. A parameters file: `aws cloudformation deploy --parameter-overrides Environment=prod` on the command line, or a JSON file with `create-stack --parameters file://parameters-prod.json`.
3. `--parameter-overrides` on the command line — wins over everything, for one deploy only.

## What is in this folder?

- `template.yaml` — the template: two parameters, one mapping, one condition, two buckets (one conditional), three outputs.
- `parameters-dev.json` / `parameters-prod.json` — parameter files for the two environments, for `create-stack`.

## Do it

Run everything from inside this lab's folder:

```bash
cd cloudformation/labs/02-parameters-mappings-conditions
cfn-lint template.yaml
```

### 1. Read the template first

```bash
cat template.yaml
```

Notice how the pieces connect: the `Environment` parameter feeds the `IsProd` condition (`!Equals [!Ref Environment, prod]`) and the `FindInMap` calls (`!FindInMap [EnvironmentConfig, !Ref Environment, LifecycleDays]`). Change one parameter, and the mapping values, the condition, and the conditional bucket all follow. That is the whole point: one value in, many decisions out.

### 2. Deploy as dev — the logs bucket should not exist

```bash
aws cloudformation deploy \
  --stack-name clouddevs-params-dev \
  --template-file template.yaml \
  --parameter-overrides Environment=dev
aws cloudformation describe-stacks --stack-name clouddevs-params-dev --query 'Stacks[0].Outputs'
```

The outputs show the app bucket and its lifecycle days (30, from the mapping). The logs bucket is not in the resources:

```bash
aws cloudformation describe-stack-resources --stack-name clouddevs-params-dev --query 'StackResources[].LogicalResourceId'
```

Only `AppBucket`. The condition was false, so the resource was never created.

### 3. Deploy as prod — with a parameters file

```bash
aws cloudformation create-stack \
  --stack-name clouddevs-params-prod \
  --template-body file://template.yaml \
  --parameters file://parameters-prod.json
aws cloudformation wait stack-create-complete --stack-name clouddevs-params-prod
aws cloudformation describe-stack-resources --stack-name clouddevs-params-prod --query 'StackResources[].LogicalResourceId'
```

Now both `AppBucket` and `LogsBucket` exist, and the lifecycle days are 90. Same template, different parameters, different result. (`deploy` also takes a parameters file, with `--parameter-overrides` — the `create-stack` form here shows the JSON file shape, which is the one you will use in scripts.)

### 4. Try a bad value — it is refused

```bash
aws cloudformation deploy \
  --stack-name clouddevs-params-dev \
  --template-file template.yaml \
  --parameter-overrides Environment=testing
```

AWS refuses it before creating anything: `testing` is not in `AllowedValues`. Same for a bucket prefix shorter than 3 characters — `MinLength` catches it. Validation at the door, not halfway through creating things.

### 5. Delete both stacks

```bash
aws cloudformation delete-stack --stack-name clouddevs-params-dev
aws cloudformation delete-stack --stack-name clouddevs-params-prod
aws cloudformation wait stack-delete-complete --stack-name clouddevs-params-dev
aws cloudformation wait stack-delete-complete --stack-name clouddevs-params-prod
```

## What you just learned

- **Parameters** are the inputs, with types, defaults, and rules (`AllowedValues`, `MinLength`) that refuse bad values before anything is created.
- **Mappings** are lookup tables; `Fn::FindInMap` reads a value by table, row, and column — the place for per-region and per-environment values.
- **Conditions** are yes/no questions (`!Equals`, `!And`, `!Or`, `!Not`); a resource with a `Condition` only exists when the answer is yes.
- Parameter values come from the template default, a parameters file, and `--parameter-overrides` — later wins.
- One template, different parameters, different stacks: dev gets one bucket, prod gets two.
