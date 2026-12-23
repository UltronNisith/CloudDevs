#!/usr/bin/env bash
# Test every CloudFormation lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash cloudformation/scripts/test-on-linux-server.sh
# Safe by design: it only lints templates and reads files. It never
# creates, updates or deletes an AWS stack. The optional
# validate-template step runs only when the AWS CLI and credentials
# are present; otherwise it is skipped, not failed.
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-cfn-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-cfn-test.log)"; fi
}

echo "== CloudDevs CloudFormation labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if cfn-lint --version >/dev/null 2>&1; then ok "cfn-lint is installed ($(cfn-lint --version))"; else bad "cfn-lint is not installed (pip install cfn-lint)"; exit 1; fi
if python3 --version >/dev/null 2>&1; then ok "python3 is installed ($(python3 --version))"; else bad "python3 is not installed"; exit 1; fi
echo

# --- Templates parse (CloudFormation YAML uses !Ref-style custom tags,
# so the parser is taught to accept any tag as a plain value) ---
echo "-- Syntax --"
if python3 -c "
import glob, json, yaml
def ctor(loader, tag_suffix, node):
    if isinstance(node, yaml.ScalarNode):
        return loader.construct_scalar(node)
    if isinstance(node, yaml.SequenceNode):
        return loader.construct_sequence(node, deep=True)
    return loader.construct_mapping(node, deep=True)
yaml.SafeLoader.add_multi_constructor('!', ctor)
yaml.SafeLoader.add_multi_constructor('tag:yaml.org,2002:', ctor)
templates = sorted(glob.glob('cloudformation/labs/**/*.yaml', recursive=True))
for f in templates:
    yaml.safe_load(open(f))
print('all templates parse as YAML:', len(templates))
params = sorted(glob.glob('cloudformation/labs/**/*.json', recursive=True))
for f in params:
    json.load(open(f))
print('all parameter files parse as JSON:', len(params))
" >/tmp/clouddevs-cfn-test.log 2>&1; then ok "all templates parse as YAML and all parameter files parse as JSON"; else bad "a template or parameter file does not parse (see /tmp/clouddevs-cfn-test.log)"; fi
echo

# --- cfn-lint on every template ---
echo "-- cfn-lint --"
for t in cloudformation/labs/01-first-stack/template.yaml \
         cloudformation/labs/02-parameters-mappings-conditions/template.yaml \
         cloudformation/labs/03-functions-and-outputs/stack-a.yaml \
         cloudformation/labs/03-functions-and-outputs/stack-b.yaml \
         cloudformation/labs/04-nested-stacks-and-change-sets/parent.yaml \
         cloudformation/labs/04-nested-stacks-and-change-sets/child-app.yaml \
         cloudformation/labs/04-nested-stacks-and-change-sets/child-logs.yaml \
         cloudformation/labs/05-real-web-stack/template.yaml; do
  check "cfn-lint passes: $t" cfn-lint "$t"
done
echo

# --- The pieces connect ---
echo "-- Cross-checks --"
# Lab 3: stack B imports exactly the export names stack A defines.
# Stack A exports two names (bucket-name, bucket-arn); stack B uses
# both — bucket-name twice, bucket-arn once.
A_EXPORTS=$(grep -c "StackName}-bucket-" cloudformation/labs/03-functions-and-outputs/stack-a.yaml)
B_DISTINCT=$(grep -o "SourceStackName}-bucket-[a-z]*" cloudformation/labs/03-functions-and-outputs/stack-b.yaml | sort -u | wc -l)
if [ "$A_EXPORTS" = "2" ] && [ "$B_DISTINCT" = "2" ]; then ok "Lab 3 stack B imports both export names stack A defines"; else bad "Lab 3 export/import names do not match (A=$A_EXPORTS, B distinct=$B_DISTINCT)"; fi
# Lab 4: the parent references child templates that exist.
if grep -q "child-app.yaml" cloudformation/labs/04-nested-stacks-and-change-sets/parent.yaml && [ -f cloudformation/labs/04-nested-stacks-and-change-sets/child-app.yaml ]; then ok "Lab 4 parent references child-app.yaml, which exists"; else bad "Lab 4 parent/child-app link is broken"; fi
if grep -q "child-logs.yaml" cloudformation/labs/04-nested-stacks-and-change-sets/parent.yaml && [ -f cloudformation/labs/04-nested-stacks-and-change-sets/child-logs.yaml ]; then ok "Lab 4 parent references child-logs.yaml, which exists"; else bad "Lab 4 parent/child-logs link is broken"; fi
if grep -q "Outputs.BucketName" cloudformation/labs/04-nested-stacks-and-change-sets/parent.yaml; then ok "Lab 4 parent reads the children's outputs"; else bad "Lab 4 parent does not read the children's outputs"; fi
# Lab 5: the protections and the moving parts are in place.
if grep -q "DeletionPolicy: Retain" cloudformation/labs/05-real-web-stack/template.yaml; then ok "Lab 5 bucket has DeletionPolicy Retain"; else bad "Lab 5 bucket is missing DeletionPolicy Retain"; fi
if grep -q "AWS::EC2::Instance" cloudformation/labs/05-real-web-stack/template.yaml && grep -q "AWS::EC2::SecurityGroup" cloudformation/labs/05-real-web-stack/template.yaml && grep -q "AWS::IAM::Role" cloudformation/labs/05-real-web-stack/template.yaml; then ok "Lab 5 has the instance, security group and IAM role"; else bad "Lab 5 is missing the instance, security group or IAM role"; fi
if grep -q "UserData" cloudformation/labs/05-real-web-stack/template.yaml && grep -q "CAPABILITY_IAM" cloudformation/labs/05-real-web-stack/README.md; then ok "Lab 5 has UserData and documents the CAPABILITY_IAM confirmation"; else bad "Lab 5 is missing UserData or the CAPABILITY_IAM note"; fi
echo

# --- AWS-side validation, only when credentials are present ---
echo "-- AWS validate-template (optional) --"
if command -v aws >/dev/null 2>&1 && aws sts get-caller-identity >/dev/null 2>&1; then
  echo "AWS credentials found — running validate-template:"
  for t in cloudformation/labs/01-first-stack/template.yaml \
           cloudformation/labs/02-parameters-mappings-conditions/template.yaml \
           cloudformation/labs/03-functions-and-outputs/stack-a.yaml \
           cloudformation/labs/03-functions-and-outputs/stack-b.yaml \
           cloudformation/labs/04-nested-stacks-and-change-sets/parent.yaml \
           cloudformation/labs/05-real-web-stack/template.yaml; do
    check "validate-template passes: $t" aws cloudformation validate-template --template-body "file://$t"
  done
else
  echo "SKIP: no AWS CLI or no credentials — validate-template not run (this is not a failure)"
fi
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
