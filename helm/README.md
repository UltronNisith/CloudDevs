# Helm — hands-on

## Helm in one sentence

Helm is the package manager for Kubernetes. Instead of writing lots of long Kubernetes files by hand for every app, you install a ready-made package — called a **chart** — and just fill in a few settings.

Think of it like an app store for Kubernetes: find the app, install it with one command, upgrade it with one command, and roll it back with one command when an update goes wrong.

## The big picture, in plain words

A few words keep coming up. Here they are, once, in plain English:

- **Chart** — a package for one app. It is a folder of files: the Kubernetes files for that app (Deployment, Service, ConfigMap…) written as **templates**, plus a small file of settings called **values**. One chart can install the same app a hundred different ways, just by changing the values.
- **Release** — one installed copy of a chart. Install the same chart twice with different settings and you get two releases, each with its own name, living side by side in the cluster. Like installing the same phone app on two phones.
- **Values** — the settings you are allowed to change without touching the chart itself: how many copies to run, which image version, which port, what greeting the app says. Values live in a file called `values.yaml`, and you can override them on the command line with `--set` or with your own values file.
- **Template** — a Kubernetes file with blanks in it. Instead of writing `replicas: 3`, you write `replicas: {{ .Values.replicaCount }}` — "fill in whatever the values file says". When you install, Helm fills in the blanks and hands the finished files to Kubernetes.
- **Repository (repo)** — a place charts are published, like an app store shelf. The best-known public one is Artifact Hub; many companies also publish their own charts (Bitnami's is the classic example).

## How it connects to Kubernetes

Everything you learned in `../kubernetes/` carries over — Helm does not replace any of it. Every chart in these labs is just the Deployments, Services, ConfigMaps and volumes from the Kubernetes labs, with the numbers that change turned into values.

The difference is who writes the files:

- In Kubernetes, **you** wrote every file by hand and ran `kubectl apply` on each one.
- In Helm, the **chart author** wrote the files once, with blanks. You run `helm install` once, and Helm fills in the blanks, applies all the files, and remembers exactly what it installed — so it can upgrade it or undo it later.

That memory is the real win. `kubectl apply` does not remember what "version 1" looked like, so going back after a bad update is manual work. Helm keeps every version as a **revision**, and `helm rollback` goes back to the last good one in one command.

Helm 3 (the version these labs use) needs nothing running in the cluster — no server side of its own. It talks to Kubernetes the same way `kubectl` does, and it stores its record of each release as a Secret inside the cluster.

## The labs

Do them in order. Each one is 15–25 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — First chart](labs/01-first-chart/README.md) | Install a real app from a public chart, list releases, and uninstall it — and see what Helm did behind the scenes |
| [02 — Values](labs/02-values/README.md) | Install the same app twice with different values, using `--set` and your own values file |
| [03 — Your own chart](labs/03-your-own-chart/README.md) | Build a chart from scratch for the Docker hello app: Chart.yaml, values.yaml, templates, helpers |
| [04 — Upgrade and rollback](labs/04-upgrade-and-rollback/README.md) | Change the app with `helm upgrade`, break it on purpose, and go back with `helm rollback` |
| [05 — Chart with config and storage](labs/05-chart-with-config-and-storage/README.md) | Add a ConfigMap and a persistent volume to your own chart, so settings and data survive upgrades and Pod restarts |

## What you need

- A working Kubernetes cluster with `kubectl` — the same minikube setup from the Kubernetes labs (`../kubernetes/labs/01-first-cluster/`).
- Helm installed. It is one small program, no server to run:

```bash
# Linux (the usual way)
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# macOS
brew install helm

# Check it works
helm version
```

- The Docker images from the Kubernetes labs (`clouddevs-hello:1.0` and `clouddevs-counter:1.0`), built and loaded into minikube the same way as before. Labs 3–5 show the exact commands again, so you do not have to go back and look them up.

## The commands you will use most

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami   # add a chart shop
helm repo update                                             # refresh the list of charts
helm search hub nginx                                        # find a chart
helm install my-web bitnami/nginx                            # install a chart as release "my-web"
helm list                                                    # what releases are installed?
helm get values my-web                                       # what settings is it running with?
helm get manifest my-web                                     # the finished Kubernetes files Helm applied
helm upgrade my-web bitnami/nginx --set replicaCount=3       # change the settings of a release
helm history my-web                                          # every version (revision) of a release
helm rollback my-web 1                                       # go back to revision 1
helm uninstall my-web                                        # remove a release and everything it made
helm template ./hello                                        # render a chart to plain files, without installing
helm lint ./hello                                            # check a chart for mistakes before installing it
```

`helm list -a` shows releases that were uninstalled too (they stay in the history until you remove them).

## A note on names

Two names keep appearing, and they are easy to mix up:

- The **chart name** is the package — `hello`, `bitnami/nginx`.
- The **release name** is your installed copy — `my-web`, `hello`, `counter`. You choose it at install time, and it is how you refer to that copy afterwards (`helm upgrade my-web ...`, `helm uninstall my-web`).

Helm uses the release name to name the things it creates, so two releases of the same chart never clash.

## After Helm

Next up is Terraform (`../terraform/`). That is the same "write down what you want, then make it real" idea, but for cloud infrastructure — servers, networks, databases — instead of apps on Kubernetes.

## Testing

See `TESTING.md` for what the test script at `scripts/test-on-linux-server.sh` checks. Same honest note as the Docker and Kubernetes labs: there is no Docker, Kubernetes or Helm in Teddy's VM, so the charts and values files here were checked for correct syntax only — the full build-and-run test waits for your Linux server.
