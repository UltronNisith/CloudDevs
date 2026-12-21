# Kubernetes (K8s)

**Status:** next — right after Docker.

## Kubernetes in one sentence

Kubernetes is the manager for containers at scale. You tell it "I want 3 copies of this app, always running", and it makes it true — across many computers, restarting failed copies, spreading the load, and updating without downtime.

If Docker is "one box, running well", Kubernetes is "hundreds of boxes, looked after automatically".

## What this folder will cover

- The big picture: cluster, node, Pod, Deployment, Service — each in plain words
- Your first cluster, locally (a safe place to practise)
- Your first Deployment: run the Docker hello app from the Docker labs, but managed
- Services: a stable address for your app, so it doesn't matter which copy answers
- Scaling up and down, and rolling updates with no downtime
- ConfigMaps and Secrets: settings and passwords, kept out of your image
- A hands-on lab, in the same style as the Docker labs

## How it connects to Docker

Everything you learned in `../docker/` carries over: images, containers, ports, volumes. Kubernetes just adds the manager on top. Lab 5 in the Docker folder (`../docker/labs/05-orchestration-overview/`) is the bridge — read it first if you haven't.
