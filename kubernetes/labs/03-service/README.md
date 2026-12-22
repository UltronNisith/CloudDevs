# Lab 3 — Service: a stable address, and two containers talking

**Goal:** run the web page and the API from Docker Lab 3 inside Kubernetes, and connect them with Services — the Kubernetes way of "talk to each other by name".

**Time:** about 25 minutes.

## The big idea, in plain words

- Pods are short-lived: they die, get replaced, and their addresses change. You cannot rely on a Pod's address.
- A **Service** is a stable address that sits in front of a set of Pods. It finds them by label, just like a Deployment does. Traffic sent to the Service is handed to one of the healthy Pods behind it.
- Inside the cluster, every Service gets a **DNS name** — its own name, like `api`. So the web app calls `http://api:5000`, and Kubernetes sorts out which API Pod answers. Same idea as Docker Lab 3 (`http://api:5000`), now done the Kubernetes way.
- A Service has types. The two you need now:
  - **ClusterIP** (the default) — reachable only *inside* the cluster. For the API: only the web app needs it.
  - **NodePort** — also opens a port on the node, so you can reach it from your own browser. For the web page: this is how you see it.

## What is in this folder?

- `web/app.py` + `web/Dockerfile` — the web page. It asks the API for a message and shows it.
- `api/app.py` + `api/Dockerfile` — the data service. It just answers with a short message.
- `deployment.yaml` — two Deployments (one for web, one for api), one copy each.
- `service.yaml` — two Services: `web` (NodePort, so you can open it) and `api` (ClusterIP, inside only).

## Do it

```bash
# 1. Build both images
docker build -t clouddevs-web:1.0 web
docker build -t clouddevs-api:1.0 api

# 2. Load them into minikube
minikube image load clouddevs-web:1.0
minikube image load clouddevs-api:1.0

# 3. Create the Deployments and the Services
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml

# 4. Check everything is running
kubectl get pods
kubectl get services
```

`kubectl get services` should show something like:

```text
NAME   TYPE        CLUSTER-IP      PORT(S)          AGE
web    NodePort    10.96.120.10    8000:30080/TCP   1m
api    ClusterIP   10.96.140.20    5000/TCP         1m
```

The web Service has a NodePort (here 30080 — yours will differ). Open it:

```bash
# Find your minikube address, then open the web page
minikube ip
# open http://<that-ip>:30080 in your browser (use your real NodePort number)
# or: curl http://$(minikube ip):30080
```

You should see the web page showing a message it fetched from the API.

## See the connection working

```bash
# Step inside the web Pod and call the API by its Service name
kubectl exec -it deploy/web -- sh
# inside:  wget -qO- http://api:5000
# then: exit
```

That `http://api:5000` works because the `api` Service has that DNS name inside the cluster — and because the web app calls `api`, not `localhost`. Same trap as Docker Lab 3: **inside a container, `localhost` means that container itself**.

```bash
# What did each side say?
kubectl logs deploy/web
kubectl logs deploy/api
```

## Try this — kill the API Pod, the page keeps working

```bash
kubectl delete pod -l app=api
kubectl get pods
```

A new API Pod appears (the Deployment replaces it, as in Lab 2) — and the web page still works, because the web app talks to the `api` **Service**, not to the Pod that just died. The address never changed. That is what a Service is for.

## Tidy up

```bash
kubectl delete -f service.yaml
kubectl delete -f deployment.yaml
```

## What you just learned

- A Service is a stable address in front of Pods that come and go. Pods change; the Service does not.
- Services are found by DNS name inside the cluster (`http://api:5000`), exactly like containers talking by name in Docker Compose.
- ClusterIP is inside-only; NodePort opens a door to the outside so you can reach an app from your browser.
- Because the web app talks to the Service, an API Pod can die and be replaced and nobody notices.
