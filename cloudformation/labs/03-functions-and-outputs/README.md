# Lab 3 — Functions and outputs: glue templates together

**Goal:** learn the intrinsic functions — `Ref`, `Sub`, `Join`, `GetAtt` — and share values between stacks with **exports** and **imports**.

**Time:** about 20 minutes.

## The big idea, in plain words

So far the templates used `!Ref` and `!GetAtt` without stopping to explain them. They are **intrinsic functions**: small built-in helpers that fill in values when the stack is created. The ones that matter most:

| Function | What it does | Example |
| --- | --- | --- |
| `!Ref AppBucket` | The resource's name or ID — for a bucket, its name | `"clouddevs-app-abc123"` |
| `!GetAtt AppBucket.Arn` | One detail (attribute) of the resource — its ARN, its address, its ID | `"arn:aws:s3:::clouddevs-app-abc123"` |
| `!Sub "hello ${Name}"` | Fill values into a piece of text. `${Name}` can be a parameter, a resource (`${AppBucket}` means its `Ref`), or a **pseudo parameter** | `"hello clouddevs"` |
| `!Join ["-", ["a", "b"]]` | Glue pieces together with a separator | `"a-b"` |
| `!FindInMap [Table, Row, Col]` | Read a value from a mapping (Lab 2) | `90` |
| `!If [IsProd, "yes", "no"]` | Pick one of two values, based on a condition (Lab 2) | `"yes"` |
| `!ImportValue name` | Read a value another stack **exported** | the bucket's name, from the other stack |

**Pseudo parameters** are values AWS fills in for free, in any template: `${AWS::StackName}` (this stack's name), `${AWS::Region}` (where it runs), `${AWS::AccountId}` (your account number), `${AWS::Partition}` (`aws`, almost always). They are how you write names and ARNs that work in any account and any region.

**Exports and imports** are how stacks talk to each other. Stack A puts a value in its `Outputs` with an `Export` name. Stack B reads it with `!ImportValue <export-name>`. The rules are simple and strict:

- Export names must be unique in a region — so this lab builds them from the stack name (`${AWS::StackName}-bucket-name`).
- A stack that exports a value cannot be deleted while another stack imports it. Delete the importer first, then the exporter — step 4 shows what happens if you forget.

## What is in this folder?

- `stack-a.yaml` — a bucket, with outputs that export its name and ARN, plus a `Sub` output showing its web address.
- `stack-b.yaml` — a logs bucket whose name is built from stack A's exported name (`Join` + `ImportValue`), and an output showing the imported ARN.

## Do it

Run everything from inside this lab's folder:

```bash
cd cloudformation/labs/03-functions-and-outputs
cfn-lint stack-a.yaml
cfn-lint stack-b.yaml
```

### 1. Deploy stack A — the exporter

```bash
aws cloudformation deploy \
  --stack-name clouddevs-exports \
  --template-file stack-a.yaml
aws cloudformation describe-stacks --stack-name clouddevs-exports --query 'Stacks[0].Outputs'
aws cloudformation list-exports --query 'Exports[?contains(Name, `clouddevs-exports`)].[Name,Value]' --output table
```

`list-exports` shows the two exported values, with their export names built from the stack name. Notice the web address output: `!Sub` filled in the bucket name and the region for you.

### 2. Deploy stack B — the importer

```bash
aws cloudformation deploy \
  --stack-name clouddevs-importer \
  --template-file stack-b.yaml \
  --parameter-overrides SourceStackName=clouddevs-exports
aws cloudformation describe-stacks --stack-name clouddevs-importer --query 'Stacks[0].Outputs'
```

Stack B's bucket is named `<stack-A-bucket>-logs` — built with `!Join` from the imported name — and one of its tags carries stack A's imported ARN. The imported ARN itself can be seen any time with `aws cloudformation list-exports`. Change stack A's bucket and stack B would follow on its next update: the value lives in one place.

### 3. Read the functions in stack B

```bash
cat stack-b.yaml
```

Three forms to notice: `Fn::ImportValue` with `Fn::Sub` inside it (a function inside a function — `Sub` builds the export name, `ImportValue` reads it; it uses the long `Fn::` form because YAML only allows one `!` tag on a value, so `!ImportValue !Sub "..."` is not valid YAML), `!Join ["-", [...]]` (glue with a hyphen), and the two-argument `!Sub` in the tag (`!Sub ["${Bucket}-logs", {Bucket: ...}]` — the second part is a map of names to values).

### 4. Try deleting A first — it will refuse

```bash
aws cloudformation delete-stack --stack-name clouddevs-exports
aws cloudformation describe-stack-events --stack-name clouddevs-exports --query 'StackEvents[0].[ResourceStatusReason]' --output text
```

The delete fails: stack B still imports the export. AWS protects the exporter. Delete in the right order:

```bash
aws cloudformation delete-stack --stack-name clouddevs-importer
aws cloudformation wait stack-delete-complete --stack-name clouddevs-importer
aws cloudformation delete-stack --stack-name clouddevs-exports
aws cloudformation wait stack-delete-complete --stack-name clouddevs-exports
```

## What you just learned

- `!Ref` gives a resource's name/ID; `!GetAtt` reads one of its attributes; `!Sub` fills values into text; `!Join` glues pieces together.
- **Pseudo parameters** (`${AWS::StackName}`, `${AWS::Region}`, `${AWS::AccountId}`) are free values AWS fills in.
- An **export** in one stack's outputs and an **`!ImportValue`** in another stack share a value between stacks — the value lives in one place.
- Export names must be unique per region; build them from the stack name.
- A stack cannot be deleted while another stack imports its exports — delete the importer first.
