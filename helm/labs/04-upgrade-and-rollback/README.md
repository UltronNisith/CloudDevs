# Lab 4 — Upgrade and rollback: change it, break it, go back

**Goal:** upgrade your own hello chart to a new version, then break it on purpose with a bad image, and roll back to the last good version with one command.

**Time:** about 20 minutes.

## The big idea, in plain words

In the Kubernetes labs, updating the app meant writing a new file and applying it — and going back meant finding the old file and applying that instead. Helm keeps a **history** of every version of a release, called **revisions**. Each `helm install` is revision 1; each `helm upgrade` adds a new revision. If a new revision turns out to be broken, `helm rollback` puts the previous one back — same settings, same files, no hunting for old YAML.

That is the safety net Helm is really for. Upgrading is easy; undoing an upgrade is the hard part, and Helm makes it one command.

## What is in this folder?

- `values-v2.yaml` — the version 2 settings: a new greeting. Nothing else changes.
- `values-broken.yaml` — the broken settings: an image tag that does not exist. This is the update that goes wrong.

Both files only list what changes. Everything else stays at the chart's defaults, exactly like Lab 2.

**Start from:** Lab 3 finished, with the `hello` chart in `../03-your-own-chart/hello/`. This lab does not build a new chart — it upgrades the one you already have.

## Do it

### 1. Install version 1

```bash
helm install hello ../03-your-own-chart/hello/
helm history hello
```

`helm history` shows one line: revision 1, status `deployed`. Check the app answers:

```bash
kubectl port-forward svc/hello 8000:8000
# in another terminal:
curl http://localhost:8000
```

You should see `Hello from Helm!` — the default greeting from the chart's `values.yaml`.

### 2. Upgrade to version 2

```bash
helm upgrade hello ../03-your-own-chart/hello/ -f values-v2.yaml
helm history hello
curl http://localhost:8000
```

Now the app says `Hello v2 from Helm`. And `helm history` shows two revisions: revision 1 (superseded — no longer running, but remembered) and revision 2 (deployed — the one running now).

Behind the scenes, Helm re-rendered the templates with the new values, updated the Deployment, and Kubernetes rolled the Pods over to the new greeting — the same rolling update you saw in Kubernetes Lab 4, only you did not write a new YAML file to trigger it.

### 3. Break it on purpose

Real updates go wrong. Here is a classic one: someone types the wrong image tag.

```bash
helm upgrade hello ../03-your-own-chart/hello/ -f values-broken.yaml
helm history hello
kubectl get pods
```

Revision 3 is now `deployed` — but look at the Pods. They are stuck: `ImagePullBackOff` or `ErrImagePull`. Kubernetes keeps trying to download an image called `clouddevs-hello:does-not-exist`, and it does not exist, so no new Pod ever becomes healthy.

Check what the app says now:

```bash
curl http://localhost:8000
```

Nothing answers, or the connection fails. The bad upgrade is live, and the good version is gone from the cluster — but not from Helm's memory.

### 4. Roll back to the last good version

```bash
helm history hello
helm rollback hello 2
helm history hello
kubectl get pods
```

`helm rollback hello 2` means "put revision 2 back" — the last good one. Helm re-applies revision 2's settings and files, Kubernetes replaces the broken Pods with good ones, and the rollback itself becomes revision 4 in the history (a rollback is a new revision that happens to contain old settings — nothing is ever deleted from the history).

Once the Pods are Running again:

```bash
curl http://localhost:8000
```

`Hello v2 from Helm` is back. The whole incident — bad update, detection, recovery — took two commands to fix.

## Try this — see exactly what changed between revisions

```bash
helm get values hello --revision 1
helm get values hello --revision 3
```

Revision 1 has the default greeting and the good image tag. Revision 3 has the broken tag. You can inspect any past revision the same way — handy when you are trying to work out what a bad update actually changed.

## Tidy up

```bash
helm uninstall hello
helm list
```

## What you just learned

- Every `helm upgrade` creates a new **revision**, and `helm history` lists them all — deployed, superseded, and failed.
- A bad upgrade can leave the app down while Helm still calls the revision `deployed` — always check the Pods (`kubectl get pods`), not just Helm's status.
- `helm rollback <release> <revision>` restores a past revision in one command, and the rollback itself becomes a new revision.
- Nothing in the history is deleted by a rollback, so you can always see what happened and go back again.
- This is the real reason teams use Helm: not the install, but the safe way back when an update goes wrong.
