# Testing the Kubernetes labs on a real Linux server

The test script is at `scripts/test-on-linux-server.sh`.
Run it from the CloudDevs repo root:

```bash
bash kubernetes/scripts/test-on-linux-server.sh
```

## What it checks

1. **Prerequisites** — `docker`, `minikube` and `kubectl` are installed, and the Docker daemon is reachable.
2. **YAML is valid** — every `.yaml` file in the labs parses cleanly.
3. **Lab 1** — the cluster starts, and the nginx Pod reaches `Running`.
4. **Lab 2** — the hello image builds, loads into minikube, the Deployment reaches 3 Pods, and deleting one Pod is healed back to 3.
5. **Lab 3** — web and API images build and load, the Services exist, and the web page answers through the NodePort with the API's message in it.
6. **Lab 4** — scaling to 3 works, and applying v2 rolls the greeting over to "Hello v2" with the app still answering.
7. **Lab 5** — the ConfigMap, Secret and PVC apply, the PVC binds, the counter answers, and the count survives deleting the Pod.

## What it needs

- A Linux server with Docker installed and the user able to run it.
- Internet access, to download minikube, kubectl and the `nginx:1.27` image (the lab apps use only Python's built-in library, so no package downloads).
- `minikube start` needs enough room for a small VM/container — the default driver uses Docker, which is already there.

## What it does not do

- It does not install software. If `minikube` or `kubectl` are missing, it says so and stops — install them with the commands in Lab 1 first.
- It does not touch anything outside the `clouddevs-*` images, the lab Deployments/Services, and a `counter-data` PVC it creates itself. It cleans all of them up at the end.
- It leaves the minikube cluster itself running (stopping it is a one-liner: `minikube stop`).

## Status

Nothing here is tested on a server yet — there is no Docker or Kubernetes in Teddy's VM. The YAML files were checked for correct syntax and the Python apps were checked for syntax errors only. The full build-and-run test waits for Saha's Linux server access.
