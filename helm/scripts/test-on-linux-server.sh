#!/usr/bin/env bash
# Test every Helm lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash helm/scripts/test-on-linux-server.sh
# Safe by design: only touches the lab releases, the images it builds,
# and a counter PVC it creates itself, and cleans them up at the end.
# Does not install software. It leaves the minikube cluster running;
# stop it yourself with: minikube stop
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-helm-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-helm-test.log)"; fi
}

cleanup() {
  helm uninstall counter >/dev/null 2>&1 || true
  helm uninstall hello >/dev/null 2>&1 || true
  helm uninstall web-big >/dev/null 2>&1 || true
  helm uninstall web-small >/dev/null 2>&1 || true
  helm uninstall my-web >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== CloudDevs Helm labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if docker --version >/dev/null 2>&1; then ok "docker is installed ($(docker --version))"; else bad "docker is not installed or not on PATH"; exit 1; fi
if docker info >/dev/null 2>&1; then ok "docker daemon is reachable"; else bad "cannot reach docker daemon (is Docker running? is this user in the docker group?)"; exit 1; fi
if minikube version >/dev/null 2>&1; then ok "minikube is installed ($(minikube version --short))"; else bad "minikube is not installed (see Kubernetes Lab 1 for install commands)"; exit 1; fi
if kubectl version --client >/dev/null 2>&1; then ok "kubectl is installed"; else bad "kubectl is not installed (see Kubernetes Lab 1 for install commands)"; exit 1; fi
if helm version >/dev/null 2>&1; then ok "helm is installed ($(helm version --short))"; else bad "helm is not installed (see the Helm README for install commands)"; exit 1; fi
echo

# --- YAML is valid (plain files) ---
echo "-- YAML syntax --"
if python3 -c "
import glob, sys, yaml
files = sorted(glob.glob('helm/labs/**/*.yaml', recursive=True))
# Chart.yaml and values.yaml are plain YAML. Values files for labs 2
# and 4 are plain YAML too. Templates are checked separately below.
for f in files:
    if '/templates/' in f:
        continue
    list(yaml.safe_load_all(open(f)))
print('all plain YAML files parse')
" >/tmp/clouddevs-helm-test.log 2>&1; then ok "all plain YAML files parse"; else bad "a plain YAML file does not parse (see /tmp/clouddevs-helm-test.log)"; fi
# Templates render to valid YAML: helm template does this for real.
if helm template hello helm/labs/03-your-own-chart/hello/ >/dev/null 2>&1; then ok "Lab 3 chart renders with helm template"; else bad "Lab 3 chart does not render"; fi
if helm template counter helm/labs/05-chart-with-config-and-storage/counter/ >/dev/null 2>&1; then ok "Lab 5 chart renders with helm template"; else bad "Lab 5 chart does not render"; fi
echo

# --- Cluster up ---
echo "-- Cluster --"
check "minikube start" minikube start
if kubectl get nodes --no-headers 2>/dev/null | grep -q " Ready "; then ok "one node is Ready"; else bad "no Ready node"; fi
echo

# --- Lab 1: first chart from a public repo ---
echo "-- Lab 1: first chart --"
check "Lab 1 Bitnami repo adds" helm repo add bitnami https://charts.bitnami.com/bitnami
check "Lab 1 repo update" helm repo update
check "Lab 1 nginx installs" helm install my-web bitnami/nginx
sleep 10
if helm status my-web 2>/dev/null | grep -q "STATUS: deployed"; then ok "Lab 1 release is deployed"; else bad "Lab 1 release is not deployed"; fi
if [ "$(kubectl get pods -l app.kubernetes.io/instance=my-web --no-headers 2>/dev/null | wc -l)" = "1" ]; then ok "Lab 1 nginx Pod is running"; else bad "Lab 1 nginx Pod is not running"; fi
check "Lab 1 release uninstalls" helm uninstall my-web
if ! helm list --no-headers 2>/dev/null | grep -q "my-web"; then ok "Lab 1 release is gone after uninstall"; else bad "Lab 1 release still listed after uninstall"; fi
echo

# --- Lab 2: values, same chart twice ---
echo "-- Lab 2: values --"
check "Lab 2 small release installs" helm install web-small bitnami/nginx -f helm/labs/02-values/values-small.yaml
check "Lab 2 big release installs" helm install web-big bitnami/nginx -f helm/labs/02-values/values-big.yaml
kubectl wait --for=condition=available deployment/web-small-nginx --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 2 small Deployment is available" || bad "Lab 2 small Deployment did not become available"
kubectl wait --for=condition=available deployment/web-big-nginx --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 2 big Deployment is available" || bad "Lab 2 big Deployment did not become available"
if [ "$(kubectl get pods -l app.kubernetes.io/instance=web-small --no-headers 2>/dev/null | wc -l)" = "1" ]; then ok "Lab 2 small release has 1 Pod"; else bad "Lab 2 small release does not have 1 Pod"; fi
if [ "$(kubectl get pods -l app.kubernetes.io/instance=web-big --no-headers 2>/dev/null | wc -l)" = "3" ]; then ok "Lab 2 big release has 3 Pods"; else bad "Lab 2 big release does not have 3 Pods"; fi
check "Lab 2 --set scales big release to 4" helm upgrade web-big bitnami/nginx --set replicaCount=4
sleep 10
if [ "$(kubectl get pods -l app.kubernetes.io/instance=web-big --no-headers 2>/dev/null | wc -l)" = "4" ]; then ok "Lab 2 big release scaled to 4 Pods with --set"; else bad "Lab 2 big release did not scale to 4 Pods"; fi
helm uninstall web-small >/dev/null 2>&1
helm uninstall web-big >/dev/null 2>&1
echo

# --- Lab 3: your own chart ---
echo "-- Lab 3: your own chart --"
check "Lab 3 hello image builds" docker build -t clouddevs-hello:1.0 helm/labs/03-your-own-chart/hello
check "Lab 3 hello image loads into minikube" minikube image load clouddevs-hello:1.0
check "Lab 3 chart passes helm lint" helm lint helm/labs/03-your-own-chart/hello
check "Lab 3 chart installs" helm install hello helm/labs/03-your-own-chart/hello
kubectl wait --for=condition=available deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 3 hello Deployment is available" || bad "Lab 3 hello Deployment did not become available"
kubectl port-forward deployment/hello 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello from Helm"; then ok "Lab 3 app answers 'Hello from Helm'"; else bad "Lab 3 app did not answer 'Hello from Helm'"; fi
kill $PF_PID 2>/dev/null || true
echo

# --- Lab 4: upgrade and rollback ---
echo "-- Lab 4: upgrade and rollback --"
check "Lab 4 upgrade to v2" helm upgrade hello helm/labs/03-your-own-chart/hello -f helm/labs/04-upgrade-and-rollback/values-v2.yaml
kubectl rollout status deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 4 v2 rollout finished" || bad "Lab 4 v2 rollout did not finish"
kubectl port-forward deployment/hello 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello v2 from Helm"; then ok "Lab 4 app answers as v2 after upgrade"; else bad "Lab 4 app did not answer as v2"; fi
kill $PF_PID 2>/dev/null || true
check "Lab 4 broken upgrade applies" helm upgrade hello helm/labs/03-your-own-chart/hello -f helm/labs/04-upgrade-and-rollback/values-broken.yaml
sleep 20
if kubectl get pods -l app.kubernetes.io/instance=hello --no-headers 2>/dev/null | grep -qE "ImagePullBackOff|ErrImagePull"; then ok "Lab 4 broken upgrade fails to pull the image (as expected)"; else bad "Lab 4 broken upgrade did not fail as expected"; fi
check "Lab 4 rollback to revision 2" helm rollback hello 2
kubectl rollout status deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 4 rollback rollout finished" || bad "Lab 4 rollback rollout did not finish"
kubectl port-forward deployment/hello 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello v2 from Helm"; then ok "Lab 4 app answers as v2 again after rollback"; else bad "Lab 4 app did not answer as v2 after rollback"; fi
kill $PF_PID 2>/dev/null || true
if helm history hello 2>/dev/null | grep -q "rollback"; then ok "Lab 4 history shows the rollback"; else bad "Lab 4 history does not show the rollback"; fi
helm uninstall hello >/dev/null 2>&1
echo

# --- Lab 5: chart with config and storage ---
echo "-- Lab 5: config and storage --"
check "Lab 5 counter image builds" docker build -t clouddevs-counter:1.0 helm/labs/05-chart-with-config-and-storage/counter
check "Lab 5 counter image loads into minikube" minikube image load clouddevs-counter:1.0
check "Lab 5 chart passes helm lint" helm lint helm/labs/05-chart-with-config-and-storage/counter
check "Lab 5 chart installs" helm install counter helm/labs/05-chart-with-config-and-storage/counter
sleep 5
if kubectl get pvc counter-data --no-headers 2>/dev/null | grep -q " Bound "; then ok "Lab 5 PVC is Bound"; else bad "Lab 5 PVC did not bind"; fi
kubectl wait --for=condition=available deployment/counter --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 5 counter is available" || bad "Lab 5 counter did not become available"
kubectl port-forward deployment/counter 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
curl -fsS http://localhost:8000 >/dev/null 2>&1
curl -fsS http://localhost:8000 >/dev/null 2>&1
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "visitor number 3"; then ok "Lab 5 count reached visitor 3"; else bad "Lab 5 count did not reach visitor 3"; fi
kubectl delete pod -l app.kubernetes.io/instance=counter >/dev/null 2>&1
kubectl wait --for=condition=available deployment/counter --timeout=120s >/dev/null 2>&1
sleep 2
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "visitor number 4"; then ok "Lab 5 count survived the Pod delete (visitor 4)"; else bad "Lab 5 count did not survive the Pod delete"; fi
check "Lab 5 greeting upgrade" helm upgrade counter helm/labs/05-chart-with-config-and-storage/counter --set greeting="Hello again from Helm"
kubectl rollout status deployment/counter --timeout=120s >/dev/null 2>&1
sleep 2
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello again from Helm! You are visitor number 5"; then ok "Lab 5 greeting changed and count survived the upgrade (visitor 5)"; else bad "Lab 5 greeting/count did not survive the upgrade"; fi
kill $PF_PID 2>/dev/null || true
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
