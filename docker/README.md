# Docker — hands-on

## Docker in one sentence

Docker lets you pack an app, plus everything it needs to run, into a **container** — a small, sealed box that runs the same on your laptop, on a server, or on someone else's laptop.

Think of it like this:

- **Image** = a recipe + a packed lunchbox. It doesn't do anything by itself, it just sits there ready.
- **Container** = the lunchbox opened and being eaten. It's a running copy of an image.
- **Dockerfile** = the recipe you write, step by step: "start from Python, copy my code in, run this command".

One image can make many containers. Change the recipe, build a new image, run new containers.

## Why bother?

Without Docker: "It works on my machine" — then it breaks on the server because Python is a different version, or a file is missing.

With Docker: the box carries its own Python, its own files, its own settings. If it runs on your machine, it runs the same way elsewhere.

## The labs

Do them in order. Each one is 10–20 minutes.

| Lab | You will learn to... |
| --- | --- |
| [01 — Build and run](labs/01-build-and-run/README.md) | Build an image from a Dockerfile and run it |
| [02 — Debug](labs/02-debug/README.md) | Find out why a container stopped, using logs and a look inside |
| [03 — Networking](labs/03-networking/README.md) | Expose a port, and connect two containers so they talk to each other |
| [04 — Storage](labs/04-storage/README.md) | Save data with volumes and bind mounts, so a restart doesn't wipe it |
| [05 — Orchestration overview](labs/05-orchestration-overview/README.md) | What orchestration is, in plain words — high level only, Kubernetes comes next |

## UBI images — standard, minimal, micro

Red Hat's free RHEL base images, the ones you'll meet in RHEL and OpenShift shops. See [ubi-images/](ubi-images/) for the full guide, with a working Dockerfile for each flavour:

- **Standard** — full `dnf`, easiest to debug, biggest image
- **Minimal** — `microdnf`, smaller, still easy to install a few packages
- **Micro** — no package manager at all, smallest; build elsewhere and copy only the finished binary in (multi-stage build)

Run `bash ubi-images/compare.sh` to build all three side by side and see the size difference for yourself.

## The 6 commands you will use most

```bash
docker build -t my-app:1.0 .     # build an image from the Dockerfile here
docker run -d -p 8000:8000 my-app:1.0   # run it in the background, open port 8000
docker ps                          # what is running right now?
docker logs my-app                 # what did it say? (first place to look when it breaks)
docker exec -it my-app sh          # step inside a running container
docker stop my-app && docker rm my-app   # stop it and tidy up
```

`-d` means "run in the background, give me my terminal back".
`-p 8000:8000` means "port 8000 on my computer → port 8000 inside the container".
`-it` means "let me type inside it".

## A note on ports

A container's port is private by default — like a room with no door to the outside. `-p` opens the door. Without it, the app runs but you can't reach it from your browser.

## After Docker

Next up is Kubernetes (`../kubernetes/`). That's orchestration done properly: many containers, many machines, automatic restarts, updates without downtime. Lab 5 gives you the big picture first, so Kubernetes doesn't feel like a jump into the deep end.
