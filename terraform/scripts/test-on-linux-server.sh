#!/usr/bin/env bash
# Test every Terraform lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash terraform/scripts/test-on-linux-server.sh
# Safe by design: Labs 1-4 only write under /tmp/clouddevs-terraform.
# Lab 5 is validated only — a plan calls AWS, and an apply creates real
# resources that cost money, so the script never runs either.
# It cleans up every state file, provider download and lab file it made.
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-terraform-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-terraform-test.log)"; fi
}
# check_fail "name" command... — passes when the command FAILS.
check_fail() {
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-terraform-test.log 2>&1; then bad "$name (it should have failed)"; else ok "$name"; fi
}

cleanup_lab() { # cleanup_lab <lab-dir> — destroy what is there, then wipe state.
  local dir="$1"
  if [ -d "$dir" ]; then
    (cd "$dir" && terraform workspace select default >/dev/null 2>&1 || true
     terraform destroy -auto-approve >/dev/null 2>&1 || true
     terraform workspace delete staging >/dev/null 2>&1 || true
     terraform workspace delete prod >/dev/null 2>&1 || true
     rm -rf .terraform terraform.tfstate terraform.tfstate.backup terraform.tfstate.d .terraform.lock.hcl)
  fi
}
cleanup() {
  cleanup_lab terraform/labs/01-first-setup
  cleanup_lab terraform/labs/02-variables-and-inputs
  cleanup_lab terraform/labs/03-modules
  cleanup_lab terraform/labs/04-workspaces-and-state
  cleanup_lab terraform/labs/05-aws-and-provisioners
  rm -rf /tmp/clouddevs-terraform
}
trap cleanup EXIT

echo "== CloudDevs Terraform labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if terraform --version >/dev/null 2>&1; then ok "terraform is installed ($(terraform version -json 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin)["terraform_version"])' 2>/dev/null || terraform --version | head -1))"; else bad "terraform is not installed (see the Terraform README for install commands)"; exit 1; fi
echo

# ================= Lab 1 =================
echo "-- Lab 1: first setup --"
cd terraform/labs/01-first-setup || exit 1
check "Lab 1 init" terraform init
check "Lab 1 fmt is clean" terraform fmt -check
check "Lab 1 validate" terraform validate
check "Lab 1 plan" terraform plan
check "Lab 1 apply" terraform apply -auto-approve
if [ -f /tmp/clouddevs-terraform/welcome.txt ] && grep -q "Hello from Terraform!" /tmp/clouddevs-terraform/welcome.txt; then ok "Lab 1 welcome file says the greeting"; else bad "Lab 1 welcome file is missing or wrong"; fi
if terraform plan -detailed-exitcode 2>/dev/null | grep -q "No changes"; then ok "Lab 1 second plan reports no changes (idempotent)"; else bad "Lab 1 second plan did not report no changes"; fi
check "Lab 1 -var changes the greeting" terraform apply -auto-approve -var 'greeting="Hello again from Terraform!"'
if grep -q "Hello again from Terraform!" /tmp/clouddevs-terraform/welcome.txt; then ok "Lab 1 -var greeting took effect"; else bad "Lab 1 -var greeting did not take effect"; fi
check "Lab 1 destroy" terraform destroy -auto-approve
if [ ! -f /tmp/clouddevs-terraform/welcome.txt ]; then ok "Lab 1 destroy removed the file"; else bad "Lab 1 destroy did not remove the file"; fi
cd ../../.. || exit 1
echo

# ================= Lab 2 =================
echo "-- Lab 2: variables and inputs --"
cd terraform/labs/02-variables-and-inputs || exit 1
check "Lab 2 init" terraform init
check "Lab 2 fmt is clean" terraform fmt -check
check "Lab 2 validate" terraform validate
check "Lab 2 apply (terraform.tfvars)" terraform apply -auto-approve
if grep -q "Hello from terraform.tfvars!" /tmp/clouddevs-terraform/welcome.txt; then ok "Lab 2 terraform.tfvars beats the defaults"; else bad "Lab 2 terraform.tfvars did not beat the defaults"; fi
check "Lab 2 apply dev.tfvars" terraform apply -auto-approve -var-file="dev.tfvars"
if grep -q "Hello from dev!" /tmp/clouddevs-terraform/welcome.txt && grep -q "Port: 8001" /tmp/clouddevs-terraform/welcome.txt; then ok "Lab 2 dev.tfvars took effect"; else bad "Lab 2 dev.tfvars did not take effect"; fi
check "Lab 2 apply prod.tfvars" terraform apply -auto-approve -var-file="prod.tfvars"
if grep -q "Hello from prod!" /tmp/clouddevs-terraform/welcome.txt && grep -q "Port: 8000" /tmp/clouddevs-terraform/welcome.txt; then ok "Lab 2 prod.tfvars took effect"; else bad "Lab 2 prod.tfvars did not take effect"; fi
if terraform plan -var-file="prod.tfvars" -var 'greeting="Hello from the command line!"' 2>/dev/null | grep -q "Hello from the command line!"; then ok "Lab 2 -var beats -var-file in the plan"; else bad "Lab 2 -var did not beat -var-file"; fi
if TF_VAR_port=8002 terraform plan 2>/dev/null | grep -q "Port: 8002"; then ok "Lab 2 TF_VAR_ sets the port"; else bad "Lab 2 TF_VAR_ did not set the port"; fi
if terraform plan -var 'api_token="top-secret-token"' 2>/dev/null | grep -q "(sensitive value)"; then ok "Lab 2 sensitive token is hidden in the plan"; else bad "Lab 2 sensitive token was not hidden in the plan"; fi
check "Lab 2 apply with token" terraform apply -auto-approve -var 'api_token="top-secret-token"'
if grep -q "top-secret-token" terraform.tfstate; then ok "Lab 2 token is in the state file (sensitive hides it from the screen, not the state)"; else bad "Lab 2 token was not found in the state file"; fi
check_fail "Lab 2 bad port is refused" terraform plan -var 'port=99999'
check_fail "Lab 2 bad environment is refused" terraform plan -var 'environment="testing"'
check "Lab 2 destroy" terraform destroy -auto-approve
cd ../../.. || exit 1
echo

# ================= Lab 3 =================
echo "-- Lab 3: modules --"
cd terraform/labs/03-modules || exit 1
check "Lab 3 init" terraform init
check "Lab 3 fmt is clean" terraform fmt -check
check "Lab 3 validate" terraform validate
check "Lab 3 apply" terraform apply -auto-approve
if grep -q "Hello from dev!" /tmp/clouddevs-terraform/dev/welcome.txt && grep -q "Hello from prod!" /tmp/clouddevs-terraform/prod/welcome.txt; then ok "Lab 3 module made both the dev and the prod copies"; else bad "Lab 3 module did not make both copies"; fi
if terraform state list 2>/dev/null | grep -q "module.dev_greeting.local_file.welcome" && terraform state list 2>/dev/null | grep -q "module.prod_greeting.local_file.welcome"; then ok "Lab 3 state holds both module copies"; else bad "Lab 3 state does not hold both module copies"; fi
check "Lab 3 change only dev" terraform apply -auto-approve -var 'dev_greeting="Hello again from dev!"'
if grep -q "Hello again from dev!" /tmp/clouddevs-terraform/dev/welcome.txt && grep -q "Hello from prod!" /tmp/clouddevs-terraform/prod/welcome.txt; then ok "Lab 3 changing dev left prod alone"; else bad "Lab 3 changing dev also changed prod"; fi
check "Lab 3 destroy" terraform destroy -auto-approve
cd ../../.. || exit 1
echo

# ================= Lab 4 =================
echo "-- Lab 4: workspaces and state --"
cd terraform/labs/04-workspaces-and-state || exit 1
check "Lab 4 init" terraform init
check "Lab 4 fmt is clean" terraform fmt -check
check "Lab 4 validate" terraform validate
check "Lab 4 apply in default" terraform apply -auto-approve
if [ -f /tmp/clouddevs-terraform/default-welcome.txt ]; then ok "Lab 4 default workspace wrote its file"; else bad "Lab 4 default workspace did not write its file"; fi
if [ -f terraform.tfstate ] && terraform state list 2>/dev/null | grep -q "random_pet.name"; then ok "Lab 4 state file holds the resources"; else bad "Lab 4 state file is missing or empty"; fi
check "Lab 4 new staging workspace" terraform workspace new staging
check "Lab 4 apply in staging" terraform apply -auto-approve
if [ -f /tmp/clouddevs-terraform/staging-welcome.txt ] && [ -f terraform.tfstate.d/staging/terraform.tfstate ]; then ok "Lab 4 staging workspace has its own file and state"; else bad "Lab 4 staging workspace is missing its file or state"; fi
check "Lab 4 new prod workspace" terraform workspace new prod
check "Lab 4 apply in prod" terraform apply -auto-approve
if [ -f /tmp/clouddevs-terraform/prod-welcome.txt ]; then ok "Lab 4 prod workspace wrote its file"; else bad "Lab 4 prod workspace did not write its file"; fi
check "Lab 4 state mv renames" terraform state mv random_pet.name random_pet.app_name
if terraform state list 2>/dev/null | grep -q "random_pet.app_name"; then ok "Lab 4 state mv renamed the resource"; else bad "Lab 4 state mv did not rename the resource"; fi
check "Lab 4 state mv renames back" terraform state mv random_pet.app_name random_pet.name
check "Lab 4 state rm forgets" terraform state rm null_resource.announce
if terraform plan 2>/dev/null | grep -q "null_resource.announce"; then ok "Lab 4 plan offers to create the forgotten resource again"; else bad "Lab 4 plan did not offer to create the forgotten resource"; fi
check "Lab 4 apply restores it" terraform apply -auto-approve
terraform workspace select staging >/dev/null 2>&1
check "Lab 4 destroy staging" terraform destroy -auto-approve
terraform workspace select prod >/dev/null 2>&1
check "Lab 4 destroy prod" terraform destroy -auto-approve
terraform workspace select default >/dev/null 2>&1
check "Lab 4 destroy default" terraform destroy -auto-approve
check "Lab 4 delete staging workspace" terraform workspace delete staging
check "Lab 4 delete prod workspace" terraform workspace delete prod
cd ../../.. || exit 1
echo

# ================= Lab 5 =================
echo "-- Lab 5: AWS, providers and provisioners (validate only) --"
cd terraform/labs/05-aws-and-provisioners || exit 1
check "Lab 5 init (downloads the AWS provider)" terraform init
check "Lab 5 fmt is clean" terraform fmt -check
check "Lab 5 validate" terraform validate
if [ -f secrets.tf.example ] && [ -f terraform.tfvars.example ]; then ok "Lab 5 secrets examples are present"; else bad "Lab 5 secrets examples are missing"; fi
cd ../../.. || exit 1
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
