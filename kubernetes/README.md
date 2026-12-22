# Kubernetes (K8s) — hands-on

## Kubernetes in one sentence

Kubernetes is the manager for containers at scale. You tell it "I want 3 copies of this app, always running", and it makes it true — across many computers, restarting failed copies, spreading the load, and updating without downtime.

If Docker is "one box, running well", Kubernetes is "hundreds of boxes, looked after automatically".

## The big picture, in plain words

A few words keep coming up. Here they are, once, in plain English:

- **Cluster** — a group of computers (real or virtual) that Kubernetes manages as one big computer. Your laptop can run a tiny one for learning.
- **Node** — one computer inside the cluster. Your laptop's cluster usually has just one node.
- **Pod** — the smallest thing Kubernetes runs. A Pod is a wrapper around one container (sometimes a couple of containers that belong together). You almost never run a Pod on its own — you let a Deployment make them for you.
- **Deployment** — a promise: "keep 3 copies of this app running". Kubernetes creates the Pods, restarts any that die, and replaces them when you update the app.
- **Service** — a stable address for your app. Pods come and go and their addresses change; a Service stays put, so other apps and your browser always know where to find it.
- **kubectl** — the command you type to talk to Kubernetes. Everything in these labs goes through it.

## How it connects to Docker

Everything you learned in `../docker/` carries over: images, containers, ports, volumes. Kubernetes just adds the manager on top. Lab 5 in the Docker folder (`../docker/labs/05-orchestration-overview/`) is the bridge — read it first if you haven't.

One difference to get used to: in Docker you typed `docker run` and it did the thing right now. In Kubernetes you **write down what you want in a YAML file** ("3 copies of this image, port 8000 open") and hand it to Kubernetes with `kubectl apply`. Kubernetes then makes reality match the file — and keeps it matching.

## The labs

Do them in order. Each one is 15–25 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — First cluster](labs/01-first-cluster/README.md) | Start a local cluster, run your first Pod, and check on it with kubectl |
| [02 — Deployment](labs/02-deployment/README.md) | Run the Docker hello app as a Deployment, and watch Kubernetes replace a Pod you delete |
| [03 — Service](labs/03-service/README.md) | Give your app a stable address, and connect a web container to an API container by name |
| [04 — Scaling and updates](labs/04-scaling-and-updates/README.md) | Scale from 1 copy to 5, and update the app with no downtime |
| [05 — Config and storage](labs/05-config-and-storage/README.md) | Keep settings out of your image (ConfigMap, Secret) and save data that survives a restart (volume) |

## The commands you will use most

```bash
kubectl get pods                    # what is running right now?
kubectl get deployments             # what promises have I made?
kubectl get services                # what stable addresses exist?
kubectl apply -f deployment.yaml    # "make reality match this file"
kubectl logs my-app-abc12-xyz       # what did this Pod say?
kubectl describe pod my-app-abc12   # full details when something is wrong
kubectl delete -f deployment.yaml   # stop it and tidy up
```

`kubectl get pods -w` watches live — new lines appear as Pods start or stop. Press `Ctrl+C` to stop watching.

## A note on images

These labs use the same small Python apps from the Docker labs, so nothing new to install. The images are built with Docker on your machine, then loaded into your local cluster (minikube) with one command — `minikube image load`. Each lab shows the exact commands. That is the only new step; after that, it is all Kubernetes.

## After Kubernetes

Next up is Helm (`../helm/`). That's the tidy way to package up everything in a lab — Deployments, Services, ConfigMaps — into one installable bundle you can reuse and share.

## Testing

See `TESTING.md` for what the test script at `scripts/test-on-linux-server.sh` checks. Same honest note as the Docker labs: there is no Docker or Kubernetes in Teddy's VM, so the YAML files here were checked for correct syntax only — the full build-and-run test waits for your Linux server.
