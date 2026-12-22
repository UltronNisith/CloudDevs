# Lab 2 — Deployment: run your Docker hello app, managed

**Goal:** take the hello app from Docker Lab 1 and run it as a Deployment — 3 copies, automatically kept alive.

**Time:** about 20 minutes.

## The big idea, in plain words

- A **Deployment** is a promise: "keep 3 copies of this app running". Kubernetes creates 3 Pods, and if one dies, it makes a new one. You never manage the Pods yourself.
- A **replica** is one copy. `replicas: 3` means 3 Pods, each running the same image.
- The Deployment finds its Pods by a **label** — a little tag like `app: hello`. The `selector` in the file says "the Pods I own are the ones tagged `app: hello`". The Pods' own `labels` must match, or Kubernetes will not count them.

## What is in this folder?

- `app.py` + `Dockerfile` — the same hello app from Docker Lab 1 (it prints its own container name, so you can tell the copies apart). Uses only Python's built-in library.
- `deployment.yaml` — the promise: 3 copies of that image, port 8000 open.

## Do it

```bash
# 1. Build the image with Docker, exactly as in Docker Lab 1
docker build -t clouddevs-hello:1.0 .

# 2. Load the image into minikube, so the cluster can see it.
#    (Your Docker images live on your machine; minikube runs in its own
#    little world, so you have to hand the image over.)
minikube image load clouddevs-hello:1.0

# 3. Make the promise
kubectl apply -f deployment.yaml

# 4. Watch the 3 Pods appear
kubectl get pods -w
```

You should end up with 3 Pods, all `Running`, with names like `hello-6f7d8b9c4-x7k2p`. The random-looking end is Kubernetes' doing: the middle part identifies the Deployment, the last part identifies the Pod.

## See the copies answering

```bash
# Pick one Pod and ask it directly (use one of the real names from kubectl get pods)
kubectl port-forward deployment/hello 8000:8000
# then, in another terminal:
curl http://localhost:8000
```

Run `curl` a few times. The container name in the answer changes — the Service-free port-forward still reaches different Pods behind the Deployment. (Lab 3 makes this tidy with a proper Service.)

## Try this — delete a Pod, watch Kubernetes replace it

This is the whole point of a Deployment:

```bash
# 1. Count the Pods
kubectl get pods

# 2. Delete one (use a real Pod name)
kubectl delete pod hello-6f7d8b9c4-x7k2p

# 3. Look again, right away — and again a few seconds later
kubectl get pods
```

A brand-new Pod appears with a new name, and the count is back to 3. You did nothing — the Deployment noticed a copy was missing and made another one. Compare with Lab 1, where a deleted Pod just stayed deleted.

```bash
# See it in the Deployment's own words
kubectl describe deployment hello
```

## Tidy up

```bash
kubectl delete -f deployment.yaml
# The Pods go away with it — the Deployment owns them.
```

## What you just learned

- A Deployment is a promise ("keep 3 copies running"), and Kubernetes keeps it without you watching.
- `replicas` sets how many copies. Labels + selector are how the Deployment finds its Pods.
- `minikube image load` hands a locally built image to your local cluster.
- Deleting a Pod in a Deployment is a shrug, not a disaster — a new one arrives on its own.
