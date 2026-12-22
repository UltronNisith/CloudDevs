# Architecture — RHEL versions, CPU architectures, and UBI

This folder answers three questions that come up again and again in DevOps, in plain words:

1. **Which RHEL am I on — 8 or 9?** And does it matter?
2. **Which CPU am I on — amd64 or arm64?** And does my container care?
3. **How does UBI tie the two together?**

## The short version

- **RHEL 8** is the older release (2019). It's in maintenance now — security fixes only, no new features, and it ends in 2029. **RHEL 9** (2022) is the current workhorse, with full support until 2027. New work should start on RHEL 9.
- **amd64** (`x86_64`) is Intel/AMD. **arm64** (`aarch64`) is Apple Silicon, AWS Graviton, and most new ARM servers. They speak different CPU languages — a binary built for one will not run natively on the other.
- **UBI** is Red Hat's free container base image, built from RHEL. **UBI 8 comes from RHEL 8, UBI 9 comes from RHEL 9** — and the same UBI tag is published for amd64, arm64, and other architectures, so Docker pulls the right variant for your machine automatically.

## The three pages

| Page | What it explains |
| --- | --- |
| [rhel-8-vs-rhel-9.md](rhel-8-vs-rhel-9.md) | RHEL 8 vs RHEL 9: release dates, support dates, kernel, Python, containers — and how to tell which one you're on |
| [amd64-vs-arm64.md](amd64-vs-arm64.md) | amd64 vs arm64: what they are, how to check yours, why an image built for one won't run on the other, and how to build for both |
| [ubi-reference.md](ubi-reference.md) | UBI as the bridge: which UBI goes with which RHEL, which architectures each UBI supports, and how to pull the right one |

## The one table to remember

| | RHEL 8 / UBI 8 | RHEL 9 / UBI 9 |
| --- | --- | --- |
| Released | May 2019 | May 2022 |
| Kernel | 4.18 | 5.14 |
| Default Python | 3.6 | 3.9 |
| Package manager | `dnf` | `dnf` (`microdnf` in minimal images) |
| Containers | Podman 3.x | Podman 4.x |
| Full support ends | May 2024 (already over) | May 2027 |
| Support ends completely | May 2029 | May 2032 |
| UBI image | `registry.access.redhat.com/ubi8/ubi` | `registry.access.redhat.com/ubi9/ubi` |
| Architectures | amd64, arm64, s390x, ppc64le | amd64, arm64, s390x, ppc64le |

## Try it — find out where you are

```bash
# Which CPU architecture is this machine?
uname -m
# x86_64 means amd64. aarch64 means arm64.

# Which RHEL is this machine (if it's RHEL)?
cat /etc/os-release

# Which architecture is your Docker using?
docker version --format '{{.Server.Arch}}'

# What architectures does a UBI image support?
docker buildx imagetools inspect registry.access.redhat.com/ubi9/ubi:latest
```

There's a small script that runs all of these for you: [examples/check-arch.sh](examples/check-arch.sh).

## How this connects to the rest of CloudDevs

- **Docker UBI guide** — [../docker/ubi-images/README.md](../docker/ubi-images/README.md) — the hands-on Dockerfiles for UBI Standard, Minimal and Micro. This `arch/` folder is the "why" behind those examples: which UBI version to pick, and which CPU it will run on.
- **Docker labs** — [../docker/README.md](../docker/README.md) — the images there are built for whatever architecture your machine is. The multi-arch example in [examples/multi-arch/](examples/multi-arch/) shows how to build one image that works on both amd64 and arm64.
- **Kubernetes** — [../kubernetes/README.md](../kubernetes/README.md) — a cluster can have amd64 nodes and arm64 nodes mixed together. Kubernetes schedules each Pod onto a node whose architecture matches its image, which is why multi-arch images matter there.
