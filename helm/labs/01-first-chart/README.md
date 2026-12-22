# Lab 1 — First chart: install a real app, then take it away

**Goal:** install a real web server (nginx) from a public chart with one command, look at what Helm created, then uninstall it cleanly.

**Time:** about 15 minutes.

**What is in this folder?** Just this README. There is nothing to write yet — the chart lives in a public repository, and Helm downloads it for you. That is the point of this lab: installing someone else's packaged app is a one-liner.

## The big idea, in plain words

So far you have written every Kubernetes file by hand. A **chart** is someone else having done that work already and packaged it up: the Deployment, the Service, and all the settings, in one folder, ready to install.

You do not copy their files and edit them. You install the package and tell it your settings. Helm fills in the blanks, applies the finished files to your cluster, and remembers the whole thing as a **release** — one installed copy, with a name you chose.

## Do it

### 1. Add the chart repository

A **repository** is a shelf of charts. Bitnami's is the classic public one — a big collection of well-kept charts for common apps.

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
```

`helm repo update` refreshes your local list of what is on the shelf, the same way updating an app store refreshes its catalogue.

### 2. Look at the chart before installing it

```bash
helm search hub nginx
helm show values bitnami/nginx | head -40
```

`helm show values` prints the chart's settings file — every knob you are allowed to turn, with its default. You will see `replicaCount`, the image name, the service type and port. You do not need to understand all of it; just notice that it is a long list, and that installing means picking a few of these instead of writing the files yourself.

### 3. Install it

```bash
helm install my-web bitnami/nginx
```

`my-web` is the **release name** — your installed copy. The chart is `bitnami/nginx`. Helm prints a block of notes telling you how to reach the app; keep the terminal open, you will use them in a moment.

### 4. See what Helm did

```bash
helm list
kubectl get pods
kubectl get svc
```

`helm list` shows one release, `my-web`, at revision 1, status `deployed`. `kubectl` shows the Pod and Service Helm created — the same kinds of objects you made by hand in the Kubernetes labs, only you did not write a single file.

Look closer at what is actually running:

```bash
helm get manifest my-web | head -60
helm get values my-web
```

- `helm get manifest` shows the finished Kubernetes files Helm applied — the templates with every blank filled in.
- `helm get values` shows the settings this release is running with. Right now they are all the chart's defaults.

### 5. Open the app in your browser

The chart's notes from step 3 tell you how. The short version:

```bash
kubectl port-forward svc/my-web-nginx 8080:80
# in another terminal:
curl http://localhost:8080
```

You should see nginx's "Welcome to nginx!" page. A real web server, running in your cluster, installed with one command.

### 6. Uninstall it

```bash
helm uninstall my-web
helm list
kubectl get pods
```

Everything Helm created is gone — the Pod, the Service, all of it. `helm list` is empty. That is the other half of the deal: because Helm remembers what it installed, it can take it all away again, with no leftover files to hunt down.

## What happened behind the scenes?

Here is the whole install, step by step:

1. **Download.** Helm fetched the `nginx` chart from the Bitnami repository — a folder of templates plus a `values.yaml` of defaults.
2. **Fill in the blanks.** Helm took the values (the defaults, since you changed nothing) and rendered the templates into plain Kubernetes files: a Deployment, a Service, and a few supporting objects.
3. **Apply.** Helm sent those finished files to your cluster, exactly as `kubectl apply` would.
4. **Remember.** Helm saved a record of this release — chart name and version, the values you used, and the finished files — as a Secret in the cluster. That record is what makes `helm list`, `helm get values`, `helm upgrade` and `helm rollback` possible. It is also why uninstalling is clean: Helm knows exactly what belongs to the release.
5. **Report.** Helm printed the notes from the chart, telling you how to reach the app.

You never wrote a YAML file, and you never typed `kubectl apply`. But nothing magical happened either — at the bottom, it is still the same Deployments and Services from the Kubernetes labs.

## Tidy up

Done already — step 6 uninstalled the release. If you want to check nothing is left:

```bash
helm list -a
kubectl get all
```

## What you just learned

- A chart is a packaged app: templates plus a values file, published in a repository.
- `helm install <release-name> <chart>` installs one copy — a release — and remembers it.
- `helm list`, `helm get values` and `helm get manifest` let you inspect a release without guessing.
- `helm uninstall` removes everything the release created, because Helm kept a record of it.
- Underneath it all, Helm is still just applying Kubernetes files — the same ones you wrote by hand.
