# Lab 4 — Scaling and updates: more copies, new version, no downtime

**Goal:** scale the hello app from 1 copy to 5 with one command, then update it to a new version — and watch the change roll out one Pod at a time, without the app ever going down.

**Time:** about 20 minutes.

## The big idea, in plain words

- **Scaling** is changing the number of copies. Busy day? More copies. Quiet night? Fewer. One command, or one number in the file.
- A **rolling update** is how Kubernetes changes the version: it replaces Pods one (or a few) at a time — new Pod up and healthy first, then the old one goes away. At no point are all the Pods down, so nobody using the app notices.
- **Rollback** is the undo button. If the new version is broken, one command takes you back to the previous version.

## What is in this folder?

- `app.py` + `Dockerfile` — the hello app again, but this time the greeting comes from an environment variable called `GREETING`. The version changes by changing that one setting, not by rebuilding the app.
- `deployment-v1.yaml` — version 1: greeting "Hello v1", 1 copy.
- `deployment-v2.yaml` — version 2: greeting "Hello v2", still 1 copy. Same image, one setting changed.

## Do it

```bash
# 1. Build the image and load it into minikube (same steps as Lab 2)
docker build -t clouddevs-hello:1.0 .
minikube image load clouddevs-hello:1.0

# 2. Start version 1
kubectl apply -f deployment-v1.yaml
kubectl get pods
```

### Scale up

```bash
# 3. From 1 copy to 5, in one command
kubectl scale deployment/hello --replicas=5

# 4. Watch them arrive
kubectl get pods -w
```

Five Pods, all `Running`. Now scale back down — the extra Pods disappear just as easily:

```bash
kubectl scale deployment/hello --replicas=2
kubectl get pods
```

### Update with no downtime

```bash
# 5. Watch the rollout as it happens (leave this running in one terminal)
kubectl rollout status deployment/hello

# 6. In another terminal, apply version 2
kubectl apply -f deployment-v2.yaml
```

Watch the rollout terminal: it reports the new Pods coming up one by one. Meanwhile, keep asking the app what it says:

```bash
kubectl port-forward deployment/hello 8000:8000
# in another terminal, run this a few times during the rollout:
curl http://localhost:8000
```

Every answer comes back — no failed requests — but the greeting changes from "Hello v1" to "Hello v2" as the new Pods take over. That is a rolling update: the app never went down.

```bash
# 7. See the history Kubernetes kept
kubectl rollout history deployment/hello
```

## Try this — roll back

Pretend v2 was a mistake:

```bash
kubectl rollout undo deployment/hello
kubectl rollout status deployment/hello
curl http://localhost:8000
```

The greeting is back to "Hello v1". One command, no panic, no rebuilding.

## Tidy up

```bash
kubectl delete -f deployment-v2.yaml
# (Deleting either version file removes the Deployment either way.)
```

## What you just learned

- `kubectl scale` changes the copy count — up for busy times, down to save resources.
- A rolling update replaces Pods gradually, so the app stays up while the version changes.
- `kubectl rollout history` and `kubectl rollout undo` are your safety net: every version is kept, and going back is one command.
- Real updates usually change the image (`image: my-app:2.0`). Here the greeting changed through a setting instead, so you could see the mechanism without rebuilding — the rollout works exactly the same way.
