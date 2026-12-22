# Lab 5 — Chart with config and storage: settings and data that survive

**Goal:** extend your own chart with a ConfigMap (the counter app's greeting) and a persistent volume (its saved count), so settings and data survive upgrades and Pod restarts.

**Time:** about 25 minutes.

## The big idea, in plain words

Labs 3 and 4 packaged the app itself. Real apps need two more things, and both belong in the chart:

- **Settings that are not part of the image.** The greeting lives in a **ConfigMap** — the same idea as Kubernetes Lab 5. Change the value, upgrade, and the app picks it up. The image never changes.
- **Data that outlives a Pod.** The count lives on a **PersistentVolumeClaim (PVC)** — the same idea as Kubernetes Lab 5. Delete the Pod, upgrade the chart, restart the app — the count keeps going, because it is stored on a volume, not inside the container.

The chart is the right place for both, because a chart is supposed to be the *whole* app: not just the Deployment, but everything the app needs to run properly. Anyone who installs your chart gets the settings and the storage with it, set up correctly, with nothing extra to remember.

## What is in this folder?

- `counter/` — the chart.
  - `Chart.yaml` — name `counter`, version `0.1.0`.
  - `values.yaml` — replica count, image, greeting, and the storage settings (on/off, size).
  - `templates/deployment.yaml` — one copy of the counter, wired to the ConfigMap and the PVC.
  - `templates/service.yaml` — one Service, so the app has a stable address.
  - `templates/configmap.yaml` — the non-secret settings: the greeting, and where the count file lives.
  - `templates/pvc.yaml` — the storage request: 1 GB, created only if `persistence.enabled` is true.
  - `templates/_helpers.tpl` — the name and label snippets.
  - `templates/NOTES.txt` — how to reach the app after installing.
- `counter/app.py` + `counter/Dockerfile` — the counter app from Kubernetes Lab 5. It counts visits, saves the number to `/data/count.txt`, and reads its greeting from the environment. Same app, same Dockerfile; only the packaging is new.

## Do it

### 1. Build the image and load it into minikube

```bash
docker build -t clouddevs-counter:1.0 counter/
minikube image load clouddevs-counter:1.0
```

### 2. Check the chart, then install it

```bash
helm lint counter/
helm template counter counter/
helm install counter counter/
helm list
kubectl get pvc
```

`kubectl get pvc` should show the claim `counter-data` with STATUS `Bound` — Kubernetes found storage for it. Then check the Pod:

```bash
kubectl get pods
kubectl logs deploy/counter
```

The logs print the greeting and where the count is being saved — proof the ConfigMap reached the app.

### 3. Visit it three times

```bash
kubectl port-forward svc/counter 8000:8000
# in another terminal:
curl http://localhost:8000   # "You are visitor number 1..."
curl http://localhost:8000   # "You are visitor number 2..."
curl http://localhost:8000   # "You are visitor number 3..."
```

### 4. Delete the Pod — the count survives

```bash
kubectl delete pod -l app.kubernetes.io/instance=counter
kubectl get pods -w
# once the new Pod is Running:
curl http://localhost:8000   # "You are visitor number 4..."
```

The Pod died; the data lived on the volume. Without the PVC, the count would have restarted at 1 — that is exactly what Kubernetes Lab 5 showed, now packaged inside a chart.

### 5. Upgrade the greeting — the count survives that too

```bash
helm upgrade counter counter/ --set greeting="Hello again from Helm"
kubectl get pods -w
# once the new Pod is Running:
curl http://localhost:8000   # "Hello again from Helm! You are visitor number 5..."
```

Two things happened at once: the greeting changed (the ConfigMap was re-rendered from the new value), and the count kept going (the PVC was untouched by the upgrade — Helm does not delete storage when it upgrades).

## Try this — turn the storage off

```bash
helm template counter counter/ --set persistence.enabled=false | grep -c "kind: PersistentVolumeClaim"
```

Zero. When `persistence.enabled` is false, the PVC template renders nothing at all — the `{{- if }}` in `templates/pvc.yaml` leaves it out. That is how one chart serves two situations: a quick test install with no storage, and a real one with it.

## One thing to know before you uninstall

```bash
helm uninstall counter
kubectl get pvc
```

The PVC is gone too — Helm removes everything the chart created, storage included. **Uninstalling deletes the saved count.** That is the correct behaviour for a lab, but it means: if the data matters, copy it out before you uninstall, or keep the release installed. (There are ways to keep a PVC after uninstall — Helm's `--keep-history` does not do it, and the usual answer is to manage storage outside the chart — but that is beyond this lab.)

## What you just learned

- A chart should package the *whole* app: Deployment, Service, ConfigMap and storage together, not just the container.
- A ConfigMap in a chart works the same as one written by hand — only now its values come from `values.yaml`, so one setting changes the greeting everywhere.
- A PVC in a chart survives Pod deletes *and* chart upgrades, because Helm only replaces the things that changed.
- `{{- if .Values.persistence.enabled }}` lets one chart cover two situations: with storage, or without.
- Uninstalling a release removes its PVC too — so back up data you care about first.
