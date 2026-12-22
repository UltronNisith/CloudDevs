# Lab 1 — First cluster: start Kubernetes on your laptop and run one Pod

**Goal:** start a small Kubernetes cluster on your own machine, run a single Pod, and check on it with kubectl.

**Time:** about 20 minutes (most of it is the first download).

## The big idea, in plain words

- A **cluster** is the group of computers Kubernetes manages. For learning, you run a tiny cluster on your own machine with a tool called **minikube** — it starts one virtual computer (a node) and runs Kubernetes on it.
- A **Pod** is the smallest thing Kubernetes runs — a wrapper around one container.
- **kubectl** is how you talk to the cluster. You type commands, it asks the cluster, and prints the answer.

## What you need

- Docker installed and running (you already have this from the Docker labs).
- Two tools: `minikube` and `kubectl`. Install them once:

```bash
# On a Linux server (the commands for Mac/Windows are on the minikube and
# Kubernetes docs pages — same tools, same idea)
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

## Do it

```bash
# 1. Start your cluster (one node, using Docker underneath)
minikube start

# 2. Check kubectl can talk to it
kubectl get nodes
```

You should see one node, with `STATUS` saying `Ready`:

```text
NAME       STATUS   ROLES           AGE   VERSION
minikube   Ready    control-plane   1m    v1.34.0
```

`control-plane` just means this node is the boss of the cluster as well as the worker. On a laptop cluster, one node does both jobs.

```bash
# 3. Run your first Pod — one copy of the tiny nginx web server
kubectl apply -f pod.yaml

# 4. Watch it start
kubectl get pods -w
```

First you will see `ContainerCreating`, then `Running`. Press `Ctrl+C` to stop watching.

```bash
# 5. Ask the Pod a question — "are you there?"
kubectl port-forward pod/hello-pod 8080:80
```

Now open http://localhost:8080 in your browser (or `curl http://localhost:8080` in another terminal). You should see nginx's welcome page. `port-forward` is a temporary door from your computer into the Pod — handy for a quick check, not how real traffic reaches an app. Lab 3 shows the proper way (a Service).

## See what you made

```bash
# Full details on the Pod
kubectl describe pod hello-pod

# What the Pod has been saying
kubectl logs hello-pod
```

`describe` is the first place to look when something is wrong: near the bottom, under `Events`, Kubernetes writes a short diary of everything it tried ("pulled the image", "started the container", or the error, if there was one).

## Try this — break it, see Kubernetes fix it

A Pod on its own is not looked after — that is the Deployment's job, in Lab 2. Prove it to yourself:

```bash
kubectl delete pod hello-pod
kubectl get pods
```

The Pod is gone, and nothing brings it back. That is normal for a bare Pod — and it is exactly why real apps use Deployments.

## Tidy up

```bash
kubectl delete -f pod.yaml
# To stop the whole cluster when you are done for the day:
minikube stop
# (Start it again tomorrow with: minikube start)
```

## What you just learned

- `minikube start` gives you a real, small Kubernetes cluster on your own machine.
- `kubectl apply -f file.yaml` tells Kubernetes "make this true".
- `kubectl get pods` shows what is running; `kubectl describe` explains what happened; `kubectl logs` shows what the app said.
- A bare Pod is fragile — nobody restarts it when it dies. Lab 2 fixes that with a Deployment.
