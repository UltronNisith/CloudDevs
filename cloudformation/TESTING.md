# Testing the CloudFormation labs on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash cloudformation/scripts/test-on-linux-server.sh
```

## What it checks

1. **Prerequisites** — `cfn-lint` is installed.
2. **Templates parse** — every `.yaml` template loads as YAML (CloudFormation's `!Ref` and friends are custom tags, so the check teaches the parser to accept them), and every parameters `.json` file is valid JSON.
3. **Lint is clean** — `cfn-lint` passes on every template, with no errors: Lab 1's bucket, Lab 2's parameters/mappings/conditions, Lab 3's exports and imports, Lab 4's parent and children, Lab 5's web stack.
4. **The pieces connect** — Lab 3's stack B imports exactly the export names stack A defines; Lab 4's parent references child templates that exist in the folder; Lab 5's bucket has `DeletionPolicy: Retain` and the instance has a security group, a role, and UserData.
5. **AWS validation, when possible** — if the AWS CLI is installed *and* credentials are configured, it also runs `aws cloudformation validate-template` on every template. If not, it says so and skips that check — it does not fail. No stack is ever created or deployed by this script.

## What it needs

- A Linux server with `cfn-lint` installed (`pip install cfn-lint`).
- No AWS account for the lint checks. An AWS account and profile only for the optional `validate-template` step, and for deploying the labs for real — which the script never does.

## What it does not do

- It does not install software. If `cfn-lint` is missing, it says so and stops — install it with `pip install cfn-lint` first.
- It does not create, update, or delete any AWS stack, and it does not touch anything outside the `cloudformation/` folder.

## Status

The templates were checked end-to-end in Teddy's VM with cfn-lint 1.64.0 — every template lints clean. No stack was deployed here: deploying needs an AWS account, and the labs' own READMEs show the deploy and delete commands for when you have one. The full test on Saha's Linux server still waits for his server access — the script is ready and waiting for it.
