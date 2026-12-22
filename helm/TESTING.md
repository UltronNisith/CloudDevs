# Testing the Helm labs on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash helm/scripts/test-on-linux-server.sh
```

## What it checks

1. **Prerequisites** — `docker`, `minikube`, `kubectl` and `helm` are installed, and the Docker daemon is reachable.
2. **YAML is valid** — every `.yaml` file in the labs parses cleanly, and every chart template renders to valid YAML when its `{{ ... }}` expressions are filled in with test values.
3. **Lab 1** — the Bitnami repo adds, and `nginx` installs as a release that reaches `deployed`, then uninstalls cleanly.
4. **Lab 2** — the same chart installs twice with different values files, the small release has 1 Pod and the big one has 3, and `--set` scales the big one to 4.
5. **Lab 3** — the hello chart passes `helm lint`, renders with `helm template`, installs, and answers `Hello from Helm` through a port-forward.
6. **Lab 4** — upgrading to the v2 values changes the greeting to `Hello v2 from Helm`, upgrading to the broken values makes the Pods fail, and `helm rollback` to revision 2 brings the v2 greeting back.
7. **Lab 5** — the counter chart passes `helm lint`, installs, its PVC binds, the count reaches visitor 3, and the count survives deleting the Pod (visitor 4) and survives a greeting upgrade (visitor 5).

## What it needs

- A Linux server with Docker installed and the user able to run it.
- Internet access, to download minikube, kubectl, Helm and the Bitnami `nginx` chart (the lab apps use only Python's built-in library, so no package downloads).
- `minikube start` needs enough room for a small VM/container — the default driver uses Docker, which is already there.

## What it does not do

- It does not install software. If `minikube`, `kubectl` or `helm` are missing, it says so and stops — install them with the commands in the Helm README and Lab 1 first.
- It does not touch anything outside the lab releases, the `clouddevs-*` images, and a `counter-data` PVC it creates itself. It cleans all of them up at the end.
- It leaves the minikube cluster itself running (stopping it is a one-liner: `minikube stop`).

## Status

Nothing here is tested on a server yet — there is no Docker, Kubernetes or Helm in Teddy's VM. The charts, values files and templates were checked for correct syntax and the Python apps were checked for syntax errors only. The full build-and-run test waits for Saha's Linux server access.
