# UBI images — standard, minimal, micro

## UBI in one sentence

UBI stands for **Universal Base Image**. It's Red Hat's free, ready-made starting point for building containers on RHEL (Red Hat Enterprise Linux) — the Linux that runs a huge number of company servers and OpenShift clusters.

Think of it like this: instead of starting from a plain empty box, you start from a box that is already RHEL — with its security updates, its package system, and its way of doing things. You add your app on top.

## Why use UBI at all?

You already met `python:3.12-slim` in Lab 1. That works fine. UBI is worth knowing because:

- **It's RHEL, for free.** You can pull UBI images, build on them, and share the result — no Red Hat subscription needed to use them. (Support from Red Hat is a separate, paid thing.)
- **It's what companies already run.** If your servers are RHEL, or your apps run on OpenShift, building on UBI means your container matches the server it will run on.
- **Security updates come from Red Hat.** The base packages are patched and maintained, so you rebuild to pick up fixes instead of hunting them yourself.
- **It's a safe default choice.** When someone says "build it on a trusted enterprise base", UBI is usually what they mean.

You don't need UBI for everything. But in DevOps interviews and in real RHEL/OpenShift shops, you will meet it constantly.

## The three flavours (plus a fourth you can ignore for now)

All three live at `registry.access.redhat.com` — that's Red Hat's public registry, no login needed to pull them.

| Image | Full name | Rough size* | Package manager | Shell / tools | In plain words |
| --- | --- | --- | --- | --- | --- |
| **Standard** | `ubi9/ubi` | ~210 MB | `dnf` (full) | Yes — bash, and lots of tools | The full RHEL box. Easiest to work with. |
| **Minimal** | `ubi9/ubi-minimal` | ~100 MB | `microdnf` (small) | Yes — bash, but fewer tools | The same idea, slimmed down. Still easy to install things. |
| **Micro** | `ubi9/ubi-micro` | ~25 MB | **None** | Almost none — don't count on debugging inside it | Just the bare bones. You build elsewhere and copy the finished app in. |

\* Sizes are approximate and change with each release — they are uncompressed sizes for UBI 9, from Red Hat's docs. Your `docker images` output will be a bit different. The *order* is what matters: micro is much smaller than minimal, which is much smaller than standard.

There is also a fourth one, `ubi-init`, for running `systemd` inside a container. You almost never need it — one app per container is the normal rule — so it's mentioned here only so the name doesn't surprise you later.

UBI 8 and UBI 10 follow the exact same pattern — just change `ubi9` to `ubi8` or `ubi10` in the image name. This folder uses **UBI 9**, because it's the most widely used right now.

## How to choose — the decision guide

Ask yourself two questions:

**1. Do I need to install packages inside the image?**
- Yes, and I want the normal tools → **Standard**
- Yes, but only a few packages → **Minimal**
- No — my app is already a finished, ready-to-run file → **Micro**

**2. Will I need to debug inside the running container?**
- Yes, I want to step inside and poke around → **Standard** (or Minimal)
- No, it's a finished production app → **Micro**

In short:

| Situation | Pick |
| --- | --- |
| Learning, experimenting, or you need lots of tools to debug | **Standard** |
| Production app in Python/Node/etc., and you want a smaller, safer image | **Minimal** |
| Production app that is one finished binary (Go, Rust, C), and you want the smallest, safest image | **Micro** |
| You need `systemd` / several services in one container | **Init** (rare — rethink the design first) |
| You are just starting out and unsure | **Standard** — get it working first, shrink it later |

The usual journey is: **Standard while you learn → Minimal for production → Micro when the app is a compiled binary.** Don't start with Micro. It will fight you while you're still learning.

## The examples in this folder

Each example is the same tiny "hello" app, built on a different UBI flavour — so you can compare them fairly.

| Example | What it shows |
| --- | --- |
| [01 — Standard, Python](examples/01-standard-python/) | `dnf install python3`, full tools, easiest to debug |
| [02 — Minimal, Python](examples/02-minimal-python/) | `microdnf install python3.11`, smaller image, same app |
| [03 — Micro, Go](examples/03-micro-go/) | Multi-stage build: compile in Standard, copy only the finished binary into Micro |

To compare all three at once, run the script in this folder:

```bash
bash compare.sh
```

It builds all three, shows their sizes side by side, runs each one, checks it answers, and cleans up.

## Quick pull-and-look

```bash
docker pull registry.access.redhat.com/ubi9/ubi:latest
docker pull registry.access.redhat.com/ubi9/ubi-minimal:latest
docker pull registry.access.redhat.com/ubi9/ubi-micro:latest

docker images | grep ubi
```

## The three Dockerfiles, side by side

### Standard — install with `dnf`

```dockerfile
FROM registry.access.redhat.com/ubi9/ubi:latest
RUN dnf install -y python3 && dnf clean all
WORKDIR /app
COPY app.py .
EXPOSE 8000
USER 1001
CMD ["python3", "app.py"]
```

`dnf clean all` matters: it deletes the downloaded package lists, so they don't bloat your image.

### Minimal — install with `microdnf`

```dockerfile
FROM registry.access.redhat.com/ubi9/ubi-minimal:latest
RUN microdnf install -y python3.11 && microdnf clean all
WORKDIR /app
COPY app.py .
EXPOSE 8000
USER 1001
CMD ["python3.11", "app.py"]
```

Same idea, different command. `microdnf` is a smaller, simpler package manager — it does install/remove/clean, and that's about it. There is no `dnf config-manager` here. Note the version in the package name: `python3.11`, and the command to run it is `python3.11` too.

### Micro — no installing at all, copy a finished binary in

```dockerfile
# Stage 1: build the app (in a full image, with tools)
FROM registry.access.redhat.com/ubi9/ubi:latest AS builder
RUN dnf install -y golang && dnf clean all
WORKDIR /build
COPY main.go .
RUN CGO_ENABLED=0 go build -o server main.go

# Stage 2: run it (in Micro — nothing but the binary)
FROM registry.access.redhat.com/ubi9/ubi-micro:latest
COPY --from=builder /build/server /server
EXPOSE 8000
USER 1001
CMD ["/server"]
```

Three things to notice:

1. **Two stages.** The first stage is a workshop with tools. The second stage is the finished product — only the binary travels.
2. **`CGO_ENABLED=0`** makes a static binary: one file that needs almost nothing else to run. That's what makes Micro possible.
3. **`CMD ["/server"]` is in list form** (called "exec form"). Micro has almost no shell, so a shell-style command like `CMD /server` would fail. Always use the list form with Micro.

Full working versions of all three are in `examples/` — copy them and change the app, don't retype from memory.

## Common mistakes

| Mistake | What happens | Fix |
| --- | --- | --- |
| Using `dnf` in a Minimal image | `dnf: command not found` | Use `microdnf` |
| Trying to `microdnf install` in a Micro image | No package manager at all | Use a multi-stage build (see example 03) |
| Using a shell command in Micro, e.g. `CMD /server` | It fails — there is (almost) no shell | Use the list form: `CMD ["/server"]` |
| Forgetting `dnf clean all` / `microdnf clean all` | Your image is bigger than it needs to be | Always clean in the same `RUN` line as the install |
| Running everything as root | Works, but it's a bad habit in production | Add `USER 1001` at the end, as the examples do |
| Installing packages that aren't in the UBI repositories | They may work on your subscribed RHEL machine but break elsewhere | Stick to UBI repositories for anything you share |

## A shortcut worth knowing: language images

Red Hat also publishes ready-made UBI images with a language already in them, for example:

- `registry.access.redhat.com/ubi9/python-312` — Python 3.12, ready to go
- `registry.access.redhat.com/ubi9/nodejs-20` — Node.js 20
- `registry.access.redhat.com/ubi9/go-toolset` — Go, for building

If you just want "UBI + Python" without installing Python yourself, start from one of those. The examples in this folder install Python by hand on purpose, so you see how it works underneath.

## Sources

- Red Hat docs, "Types of container images" (RHEL 9) — the four UBI images, and what each one is for: https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/building_running_and_managing_containers/assembly_types-of-container-images_building-running-and-managing-containers
- Red Hat docs, "Adding software to a UBI container" — `dnf` on Standard, `microdnf` on Minimal, multi-stage on Micro: https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/building_running_and_managing_containers/adding-software-to-a-ubi-container
- Red Hat Developer, "Build lightweight and secure container images using RHEL UBI" — size and package-count comparison: https://developers.redhat.com/articles/2021/11/30/build-lightweight-and-secure-container-images-using-rhel-ubi

Sizes above are approximate — check `docker images` after you build, that's the real number for your machine.

## Which UBI version, and which CPU?

That's in [../arch/README.md](../arch/README.md) — RHEL 8 vs 9, amd64 vs arm64, and a UBI reference table that maps them together. Short version: UBI 9 matches RHEL 9, and the same UBI tag is published for amd64, arm64, s390x and ppc64le, so Docker pulls the right variant for your machine.
