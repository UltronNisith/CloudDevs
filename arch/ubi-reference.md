# UBI reference — which UBI, which RHEL, which architecture

This page is the cheat sheet that ties the other two pages together. For the full UBI guide — Standard vs Minimal vs Micro, with working Dockerfiles — see [../docker/ubi-images/README.md](../docker/ubi-images/README.md). This page is only about **versions and architectures**.

## The mapping

| RHEL version | UBI version | UBI image names | Default Python in the base image |
| --- | --- | --- | --- |
| RHEL 8 | UBI 8 | `ubi8/ubi`, `ubi8/ubi-minimal`, `ubi8/ubi-micro`, `ubi8/ubi-init` | 3.6 (`python3` not installed by default) |
| RHEL 9 | UBI 9 | `ubi9/ubi`, `ubi9/ubi-minimal`, `ubi9/ubi-micro`, `ubi9/ubi-init` | 3.9 |
| RHEL 10 | UBI 10 | `ubi10/ubi`, `ubi10/ubi-minimal`, `ubi10/ubi-micro`, `ubi10/ubi-init` | 3.12 |

Rule: **the UBI number matches the RHEL number.** UBI 9 is built from RHEL 9. If your servers run RHEL 9, build on UBI 9. New work starts on UBI 9.

## Architectures: one tag, several variants

UBI images are **multi-arch**. The same tag is published for all of these architectures:

| Architecture | Docker platform | Linux name | Example hardware |
| --- | --- | --- | --- |
| amd64 | `linux/amd64` | `x86_64` | Intel/AMD servers and laptops |
| arm64 | `linux/arm64` | `aarch64` | Apple Silicon, AWS Graviton, Ampere |
| s390x | `linux/s390x` | `s390x` | IBM Z mainframes |
| ppc64le | `linux/ppc64le` | `ppc64le` | IBM Power |

You can see this in Red Hat's own update notices: each UBI release lists separate image digests under headings like `amd64`, `arm64`, `s390x` and `ppc64le`. Same tag, different digest per architecture — that's the multi-arch manifest list at work (see [amd64-vs-arm64.md](amd64-vs-arm64.md)).

## Pulling UBI

UBI images are free to pull, with no login, from Red Hat's public registry:

```bash
# UBI 9, Standard — Docker pulls the variant for your machine automatically
docker pull registry.access.redhat.com/ubi9/ubi:latest

# UBI 9, Minimal and Micro
docker pull registry.access.redhat.com/ubi9/ubi-minimal:latest
docker pull registry.access.redhat.com/ubi9/ubi-micro:latest

# UBI 8, Standard (only if you specifically need RHEL 8)
docker pull registry.access.redhat.com/ubi8/ubi:latest
```

`registry.redhat.io` is the *other* Red Hat registry — that's the authenticated one, for the full (non-UBI) `rhel9` images, and it needs a Red Hat login. For UBI, use `registry.access.redhat.com` — no login needed.

## Checking what architectures a UBI image supports

```bash
# List every platform variant in the tag
docker buildx imagetools inspect registry.access.redhat.com/ubi9/ubi:latest

# Pull a specific architecture on purpose (useful for testing)
docker pull --platform linux/arm64 registry.access.redhat.com/ubi9/ubi:latest
docker pull --platform linux/amd64 registry.access.redhat.com/ubi9/ubi:latest
```

## Picking a UBI: the decision in one paragraph

1. **Which RHEL?** Match your servers. New work: **UBI 9**. Only use UBI 8 if something you depend on still needs RHEL 8.
2. **Which flavour?** Standard to learn and debug, Minimal for production apps in Python/Node/etc., Micro for a single compiled binary. Full guide: [../docker/ubi-images/README.md](../docker/ubi-images/README.md).
3. **Which architecture?** Don't pick one — build **multi-arch** (`linux/amd64,linux/arm64`) so the same tag works on Intel servers, Apple Silicon laptops and Graviton instances. Example: [examples/multi-arch/](examples/multi-arch/).

## Language images, by UBI version

Red Hat also publishes UBI images with a language already installed. The number in the name is the *language* version, the `ubi9` part is the RHEL version:

```bash
registry.access.redhat.com/ubi9/python-312   # Python 3.12 on UBI 9
registry.access.redhat.com/ubi9/python-311   # Python 3.11 on UBI 9
registry.access.redhat.com/ubi9/python-39    # Python 3.9 on UBI 9
registry.access.redhat.com/ubi8/python-311   # Python 3.11 on UBI 8
registry.access.redhat.com/ubi9/nodejs-20    # Node.js 20 on UBI 9
registry.access.redhat.com/ubi9/go-toolset   # Go toolchain on UBI 9
```

These are multi-arch too.

## Sources

- Red Hat UBI 9 update notice, listing amd64 / arm64 / s390x / ppc64le digests for the same images: https://access.redhat.com/errata/RHBA-2025:22409
- Red Hat UBI 8 update notice, same multi-arch pattern: https://access.redhat.com/errata/RHBA-2026:101590
- Red Hat docs, "Types of container images" (UBI 8/9/10, the four flavours): https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/building_running_and_managing_containers/assembly_types-of-container-images_building-running-and-managing-containers
