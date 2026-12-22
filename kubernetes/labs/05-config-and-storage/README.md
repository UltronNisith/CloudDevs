# Lab 5 — Config and storage: settings out of the image, data that survives

**Goal:** run the counter app from Docker Lab 4 in Kubernetes, with its settings in a ConfigMap, its password in a Secret, and its saved count on a volume that survives a Pod restart.

**Time:** about 25 minutes.

## The big idea, in plain words

- A **ConfigMap** holds settings that are not secret — a greeting, a colour, a feature on/off. The app reads them as environment variables. Change the setting in one place, restart the Pods, and every copy picks it up.
- A **Secret** holds things that are secret — passwords, API keys. It looks like a ConfigMap, but Kubernetes stores it separately and keeps it out of plain sight (it is base64-encoded in the file, and shown masked in most outputs).
- A **PersistentVolumeClaim (PVC)** is asking the cluster for storage: "I need 1 GB that keeps existing even if my Pod dies". Kubernetes finds somewhere to put it. The Pod then **mounts** it at a folder — here, `/data` — and the app writes its count file there.
- The golden rule behind all three: **keep the image the same everywhere, and put what changes (settings, secrets, data) outside it.** That is what makes the same image safe to run in learning, in testing, and in production.

## What is in this folder?

- `app.py` + `Dockerfile` — the counter app from Docker Lab 4. It counts visits and saves the number to `/data/count.txt`. It also reads a `GREETING` and a `DB_PASSWORD` from its environment, and prints them (masked) when it starts — so you can see the ConfigMap and Secret arriving.
- `configmap.yaml` — the non-secret settings: `GREETING: "Hello from Kubernetes"`.
- `secret.yaml` — the password. The value in the file is base64 — that is encoding, not encryption. Anyone who can read the file can decode it, so never put a real password in a Git repo. For learning, it is fine.
- `pvc.yaml` — the storage request: 1 GB, called `counter-data`.
- `deployment.yaml` — one copy of the counter, wired to all three: settings from the ConfigMap, password from the Secret, `/data` mounted from the PVC.

## Do it

```bash
# 1. Build the image and load it into minikube (same steps as Lab 2)
docker build -t clouddevs-counter:1.0 .
minikube image load clouddevs-counter:1.0

# 2. Create the settings, the secret, and the storage request
kubectl apply -f configmap.yaml
kubectl apply -f secret.yaml
kubectl apply -f pvc.yaml

# 3. Check the storage request is fulfilled (STATUS should say Bound)
kubectl get pvc

# 4. Start the app
kubectl apply -f deployment.yaml
kubectl get pods -w
```

### See the settings arrive

```bash
# The app prints its settings when it starts (password masked)
kubectl logs deploy/counter

# The Pod's own view of its environment
kubectl exec deploy/counter -- env | grep -E 'GREETING|DB_PASSWORD'
```

### See the data survive

```bash
kubectl port-forward deployment/counter 8000:8000
# in another terminal:
curl http://localhost:8000   # "You are visitor number 1..."
curl http://localhost:8000   # "You are visitor number 2..."
curl http://localhost:8000   # "You are visitor number 3..."
```

Now delete the Pod — the Deployment makes a new one (Lab 2) — and ask again:

```bash
kubectl delete pod -l app=counter
kubectl get pods -w
# once the new Pod is Running:
curl http://localhost:8000   # "You are visitor number 4..."
```

The count kept going. The Pod died; the data lived on the volume. Without the PVC, the count would have restarted at 1.

## Try this — change a setting, restart, see it change

```bash
# Edit the ConfigMap (change the GREETING)
kubectl edit configmap counter-settings

# ConfigMaps don't auto-reload into a running Pod — restart it:
kubectl rollout restart deployment/counter
kubectl logs deploy/counter
```

The new greeting shows up in the logs. (In real teams, changing the ConfigMap file and re-applying it, then restarting, is the normal flow.)

## Tidy up

```bash
kubectl delete -f deployment.yaml
kubectl delete -f pvc.yaml
kubectl delete -f configmap.yaml
kubectl delete -f secret.yaml
```

## What you just learned

- ConfigMap = settings that are not secret. Secret = passwords and keys. Both reach the app as environment variables, and neither is baked into the image.
- A Secret in YAML is base64-encoded — that hides it from a casual glance, but it is not real encryption. Never commit a real password to Git.
- A PersistentVolumeClaim asks the cluster for storage that outlives a Pod. Mount it at a folder, and the app's data survives restarts, deletes, and updates.
- This is the pattern real apps use: same image everywhere, settings and secrets supplied from outside, data on a volume.
