# Lab 3 — Your own chart: package the hello app yourself

**Goal:** build a chart from scratch for the hello app from the Docker/Kubernetes labs, install it with Helm, and see it answer.

**Time:** about 25 minutes.

## The big idea, in plain words

Labs 1 and 2 used someone else's chart. Now you write one. A chart is just a folder with a fixed shape:

- `Chart.yaml` — the chart's ID card: its name and version.
- `values.yaml` — the settings, with their defaults.
- `templates/` — the Kubernetes files, with blanks where the values go.
- `templates/_helpers.tpl` — small reusable snippets, so you write each name and label once instead of copying it into every file.

There is a shortcut, `helm create hello`, that generates a full chart for you — but it comes with extra files (tests, service accounts, autoscaling) that hide the shape of it. This lab writes the chart by hand, trimmed to the essentials, so every line is one you understand. Once you have done it once by hand, `helm create` makes sense as a time-saver.

## What is in this folder?

- `hello/` — the chart itself.
  - `Chart.yaml` — name `hello`, version `0.1.0`.
  - `values.yaml` — replica count, image, port, and the greeting the app says.
  - `templates/deployment.yaml` — one Deployment, with the greeting passed in as an environment variable.
  - `templates/service.yaml` — one Service, so the app has a stable address.
  - `templates/_helpers.tpl` — the name and label snippets both files share.
  - `templates/NOTES.txt` — the message Helm prints after installing, telling you how to reach the app.
- `hello/app.py` + `hello/Dockerfile` — the hello app from Kubernetes Lab 4. Its greeting comes from the `GREETING` environment variable, so the chart can change what it says just by changing a value — no rebuild needed. Same app, same Dockerfile; only the packaging is new.

## Do it

### 1. Build the image and load it into minikube

Same steps as Kubernetes Lab 2 — nothing new here:

```bash
docker build -t clouddevs-hello:1.0 hello/
minikube image load clouddevs-hello:1.0
```

### 2. Check the chart for mistakes — before installing anything

```bash
helm lint hello/
helm template hello hello/
```

- `helm lint` checks the chart's shape: is `Chart.yaml` valid, do the templates parse, are the values used anywhere? Fix anything it complains about before going on.
- `helm template` renders the chart into plain Kubernetes files and prints them, without touching the cluster. Read the output: you should recognise the Deployment and Service from Kubernetes Labs 2 and 3, with `replicas: 2` and the greeting filled in from `values.yaml`. This is the single most useful debugging command in Helm — if the rendered files look wrong, the install will be wrong too.

### 3. Install it

```bash
helm install hello hello/
helm list
kubectl get pods
```

Two things to notice in the install output:

- Helm prints the chart's `NOTES.txt` — your own instructions for reaching the app. That text is part of the chart, and it is the first thing a user sees after installing.
- The chart path is `hello/` (a folder), not a repository name like `bitnami/nginx`. A chart on your disk works exactly like a chart from a repo.

### 4. See it answer

```bash
kubectl port-forward svc/hello 8000:8000
# in another terminal:
curl http://localhost:8000
```

You should see `Hello from Helm!` — the greeting from the chart's `values.yaml`, read by the app from its environment.

### 5. Change the greeting — without touching the chart

```bash
helm upgrade hello hello/ --set greeting="Hello from my values"
curl http://localhost:8000
```

The message changes. You did not rebuild the image, and you did not edit the chart. You changed a value, and Helm re-rendered the templates and updated the Deployment. That is the whole point of values — and it is the warm-up for Lab 4, where upgrades and rollbacks get serious.

## Tidy up

```bash
helm uninstall hello
helm list
```

## What you just learned

- A chart is a folder: `Chart.yaml` (the ID card), `values.yaml` (the settings), `templates/` (the Kubernetes files with blanks).
- `{{ .Values.greeting }}` in a template means "fill in the greeting from the values file". Helm renders the templates into plain Kubernetes files before applying them.
- `helm lint` checks a chart; `helm template` shows you the finished files without installing.
- `helm install <release> <chart-folder>` works for a chart on your own disk, the same as one from a repository.
- Changing a value and running `helm upgrade` changes the running app — no rebuild, no hand-editing YAML.
