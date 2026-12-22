#!/usr/bin/env bash
# Test every Kubernetes lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash kubernetes/scripts/test-on-linux-server.sh
# Safe by design: only touches the lab Deployments, Services, Pods, PVC and
# images it creates itself, and cleans them up at the end. Does not install software.
# It leaves the minikube cluster running; stop it yourself with: minikube stop
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-k8s-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-k8s-test.log)"; fi
}

cleanup() {
  kubectl delete -f kubernetes/labs/05-config-and-storage/deployment.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/05-config-and-storage/pvc.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/05-config-and-storage/configmap.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/05-config-and-storage/secret.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/04-scaling-and-updates/deployment-v2.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/03-service/service.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/03-service/deployment.yaml >/dev/null 2>&1 || true
  kubectl delete -f kubernetes/labs/02-deployment/deployment.yaml >/dev/null 2>&1 || true
  kubectl delete pod hello-pod >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== CloudDevs Kubernetes labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if docker --version >/dev/null 2>&1; then ok "docker is installed ($(docker --version))"; else bad "docker is not installed or not on PATH"; exit 1; fi
if docker info >/dev/null 2>&1; then ok "docker daemon is reachable"; else bad "cannot reach docker daemon (is Docker running? is this user in the docker group?)"; exit 1; fi
if minikube version >/dev/null 2>&1; then ok "minikube is installed ($(minikube version --short))"; else bad "minikube is not installed (see Lab 1 for install commands)"; exit 1; fi
if kubectl version --client >/dev/null 2>&1; then ok "kubectl is installed ($(kubectl version --client -o json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["clientVersion"]["gitVersion"])' 2>/dev/null || echo ok))"; else bad "kubectl is not installed (see Lab 1 for install commands)"; exit 1; fi
echo

# --- YAML is valid ---
echo "-- YAML syntax --"
if python3 -c "
import glob, sys, yaml
for f in sorted(glob.glob('kubernetes/labs/**/*.yaml', recursive=True)):
    list(yaml.safe_load_all(open(f)))
print('all YAML files parse')
" >/tmp/clouddevs-k8s-test.log 2>&1; then ok "all lab YAML files parse"; else bad "a lab YAML file does not parse (see /tmp/clouddevs-k8s-test.log)"; fi
echo

# --- Cluster up ---
echo "-- Cluster --"
check "minikube start" minikube start
if kubectl get nodes --no-headers 2>/dev/null | grep -q " Ready "; then ok "one node is Ready"; else bad "no Ready node"; fi
echo

# --- Lab 1: first Pod ---
echo "-- Lab 1: first cluster --"
check "Lab 1 Pod applies" kubectl apply -f kubernetes/labs/01-first-cluster/pod.yaml
kubectl wait --for=condition=Ready pod/hello-pod --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 1 Pod is Ready" || bad "Lab 1 Pod did not become Ready"
kubectl delete -f kubernetes/labs/01-first-cluster/pod.yaml >/dev/null 2>&1
echo

# --- Lab 2: Deployment, self-healing ---
echo "-- Lab 2: Deployment --"
check "Lab 2 image builds" docker build -t clouddevs-hello:1.0 kubernetes/labs/02-deployment
check "Lab 2 image loads into minikube" minikube image load clouddevs-hello:1.0
check "Lab 2 Deployment applies" kubectl apply -f kubernetes/labs/02-deployment/deployment.yaml
kubectl wait --for=condition=available deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 2 Deployment is available" || bad "Lab 2 Deployment did not become available"
if [ "$(kubectl get pods -l app=hello --no-headers 2>/dev/null | wc -l)" = "3" ]; then ok "Lab 2 has 3 Pods"; else bad "Lab 2 does not have 3 Pods"; fi
VICTIM="$(kubectl get pods -l app=hello --no-headers -o custom-columns=:metadata.name 2>/dev/null | head -1)"
kubectl delete pod "$VICTIM" >/dev/null 2>&1
sleep 15
if [ "$(kubectl get pods -l app=hello --no-headers 2>/dev/null | wc -l)" = "3" ]; then ok "Lab 2 healed back to 3 Pods after a delete"; else bad "Lab 2 did not heal back to 3 Pods"; fi
kubectl delete -f kubernetes/labs/02-deployment/deployment.yaml >/dev/null 2>&1
echo

# --- Lab 3: Service, web + api ---
echo "-- Lab 3: Service --"
check "Lab 3 web image builds" docker build -t clouddevs-web:1.0 kubernetes/labs/03-service/web
check "Lab 3 api image builds" docker build -t clouddevs-api:1.0 kubernetes/labs/03-service/api
check "Lab 3 web image loads" minikube image load clouddevs-web:1.0
check "Lab 3 api image loads" minikube image load clouddevs-api:1.0
check "Lab 3 Deployments apply" kubectl apply -f kubernetes/labs/03-service/deployment.yaml
check "Lab 3 Services apply" kubectl apply -f kubernetes/labs/03-service/service.yaml
kubectl wait --for=condition=available deployment/web --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 3 web Deployment is available" || bad "Lab 3 web Deployment did not become available"
kubectl wait --for=condition=available deployment/api --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 3 api Deployment is available" || bad "Lab 3 api Deployment did not become available"
NODE_IP="$(minikube ip 2>/dev/null)"
sleep 2
if curl -fsS "http://$NODE_IP:30080" 2>/dev/null | grep -q "Hello from the API"; then ok "Lab 3 web page shows the API message via NodePort"; else bad "Lab 3 web page did not show the API message"; fi
kubectl delete -f kubernetes/labs/03-service/service.yaml >/dev/null 2>&1
kubectl delete -f kubernetes/labs/03-service/deployment.yaml >/dev/null 2>&1
echo

# --- Lab 4: scaling and rolling update ---
echo "-- Lab 4: scaling and updates --"
check "Lab 4 v1 applies" kubectl apply -f kubernetes/labs/04-scaling-and-updates/deployment-v1.yaml
kubectl wait --for=condition=available deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 4 v1 is available" || bad "Lab 4 v1 did not become available"
kubectl scale deployment/hello --replicas=3 >/dev/null 2>&1
sleep 10
if [ "$(kubectl get pods -l app=hello --no-headers 2>/dev/null | wc -l)" = "3" ]; then ok "Lab 4 scaled to 3 Pods"; else bad "Lab 4 did not scale to 3 Pods"; fi
kubectl scale deployment/hello --replicas=1 >/dev/null 2>&1
check "Lab 4 v2 applies (rolling update)" kubectl apply -f kubernetes/labs/04-scaling-and-updates/deployment-v2.yaml
kubectl rollout status deployment/hello --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 4 rollout finished" || bad "Lab 4 rollout did not finish"
kubectl port-forward deployment/hello 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "Hello v2"; then ok "Lab 4 app answers as v2 after the update"; else bad "Lab 4 app did not answer as v2"; fi
kill $PF_PID 2>/dev/null || true
kubectl delete -f kubernetes/labs/04-scaling-and-updates/deployment-v2.yaml >/dev/null 2>&1
echo

# --- Lab 5: ConfigMap, Secret, PVC ---
echo "-- Lab 5: config and storage --"
check "Lab 5 counter image builds" docker build -t clouddevs-counter:1.0 kubernetes/labs/05-config-and-storage
check "Lab 5 counter image loads" minikube image load clouddevs-counter:1.0
check "Lab 5 ConfigMap applies" kubectl apply -f kubernetes/labs/05-config-and-storage/configmap.yaml
check "Lab 5 Secret applies" kubectl apply -f kubernetes/labs/05-config-and-storage/secret.yaml
check "Lab 5 PVC applies" kubectl apply -f kubernetes/labs/05-config-and-storage/pvc.yaml
sleep 5
if kubectl get pvc counter-data --no-headers 2>/dev/null | grep -q " Bound "; then ok "Lab 5 PVC is Bound"; else bad "Lab 5 PVC did not bind"; fi
check "Lab 5 Deployment applies" kubectl apply -f kubernetes/labs/05-config-and-storage/deployment.yaml
kubectl wait --for=condition=available deployment/counter --timeout=120s >/dev/null 2>&1 \
  && ok "Lab 5 counter is available" || bad "Lab 5 counter did not become available"
kubectl port-forward deployment/counter 8000:8000 >/dev/null 2>&1 &
PF_PID=$!
sleep 3
curl -fsS http://localhost:8000 >/dev/null 2>&1
curl -fsS http://localhost:8000 >/dev/null 2>&1
kubectl delete pod -l app=counter >/dev/null 2>&1
kubectl wait --for=condition=available deployment/counter --timeout=120s >/dev/null 2>&1
sleep 2
if curl -fsS http://localhost:8000 2>/dev/null | grep -q "visitor number 3"; then ok "Lab 5 count survived the Pod delete (visitor 3)"; else bad "Lab 5 count did not survive the Pod delete"; fi
kill $PF_PID 2>/dev/null || true
echo

echo "== Done: $PASS passed, $FAIL failed =="
[ "$FAIL" = "0" ]
