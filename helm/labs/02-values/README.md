# Lab 2 — Values: the same app, twice, with different settings

**Goal:** install the same nginx chart twice — once small, once big — by changing only the values, never the chart. See how values change the result, and how to inspect what a release is running with.

**Time:** about 20 minutes.

## The big idea, in plain words

A chart is a recipe with blanks. The **values** are what you fill the blanks with. Change the values and you change the installed app — more copies, a different port, a different message — without ever opening the chart's files.

There are three ways to set values, and you will use all three in this lab:

1. **The chart's defaults** — the `values.yaml` inside the chart. Used when you say nothing.
2. **`--set` on the command line** — quick, for one or two changes: `--set replicaCount=3`.
3. **Your own values file** — a small YAML file with just the settings you want to change: `helm install my-web bitnami/nginx -f my-values.yaml`.

Your file only lists what you want to change. Everything else stays at the chart's default. That is the point: your values file is short, the chart stays untouched, and you can keep your file in Git next to your notes.

## What is in this folder?

- `values-small.yaml` — one copy of nginx, reachable only inside the cluster (ClusterIP).
- `values-big.yaml` — three copies of nginx, reachable from outside the cluster (NodePort).

## Do it

### 1. Install the small one

```bash
helm install web-small bitnami/nginx -f values-small.yaml
helm list
kubectl get pods -l app.kubernetes.io/instance=web-small
```

One Pod. The values file said `replicaCount: 1`, so Helm rendered the Deployment with one copy.

### 2. Install the big one — same chart, different values

```bash
helm install web-big bitnami/nginx -f values-big.yaml
helm list
kubectl get pods -l app.kubernetes.io/instance=web-big
```

Three Pods, and a different Service type. Two releases of the same chart, living side by side, not interfering with each other — Helm names everything after the release, so `web-small` and `web-big` never clash.

### 3. Compare what each release is running with

```bash
helm get values web-small
helm get values web-big
```

Each command shows only the values that release was installed with. Same chart, different answers — because the values are stored per release, not per chart.

To see the full picture, including the defaults each release is using:

```bash
helm get values web-small --all
```

### 4. Change a value on the fly with `--set`

No file needed for a quick change. Give the big release a fourth copy:

```bash
helm upgrade web-big bitnami/nginx --set replicaCount=4
helm get values web-big
kubectl get pods -l app.kubernetes.io/instance=web-big
```

Four Pods now. Notice two things:

- `helm upgrade` is the same command you will use for real updates in Lab 4 — changing a value and upgrading is how updates happen.
- The release is now at **revision 2**. Every upgrade adds a revision, and Helm remembers them all. That is what makes rollback possible.

`--set` is handy for one-off changes. For anything you want to keep and repeat, put it in a values file instead — a file can be saved, shared, and reviewed; a `--set` on a command line is forgotten the moment the terminal closes.

### 5. Look at the finished files

Pick one release and see what Helm actually applied:

```bash
helm get manifest web-big | grep -A2 "replicas:"
helm get manifest web-small | grep -A2 "replicas:"
```

`web-big` says 4, `web-small` says 1. Same template, different filled-in values. That is the whole trick of Helm: one template, many possible results.

## Tidy up

```bash
helm uninstall web-small
helm uninstall web-big
helm list
```

## What you just learned

- Values are the settings you change without touching the chart. The chart stays the same; the release changes.
- `--set` is for quick one-off changes; a values file (`-f`) is for settings you want to keep.
- Your values file only lists what you want to change — everything else falls back to the chart's defaults.
- The same chart can be installed many times as different releases, each with its own values.
- Every `helm upgrade` creates a new revision, and Helm remembers each one.
