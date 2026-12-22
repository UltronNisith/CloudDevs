# amd64 vs arm64

## CPU architecture in one sentence

A CPU architecture is the language a processor speaks. **amd64** and **arm64** are two different languages — a program compiled for one will not run natively on the other, even though it's the "same" program.

## The two names, decoded

| Docker name | Linux name | Also called | Whose chips? | Where you'll meet it |
| --- | --- | --- | --- | --- |
| `amd64` | `x86_64` | x86-64 | Intel and AMD | Most laptops (Intel), most servers, most CI runners, most cloud instances until recently |
| `arm64` | `aarch64` | AArch64, ARM64 | Arm (licensed to Apple, AWS, Ampere, Qualcomm…) | Apple Silicon Macs (M1/M2/M3/M4), AWS Graviton, Ampere servers, Raspberry Pi 4/5, phones |

The naming is confusing on purpose, it feels like. Remember it this way:

- **amd64 = x86_64.** AMD invented the 64-bit version of x86, Intel adopted it. The name stuck even though Intel chips use it too.
- **arm64 = aarch64.** The 64-bit version of ARM, introduced with ARMv8-A. `uname -m` on Linux says `aarch64`; Docker says `arm64`. Same thing.

## Why it matters for containers

A container is **not** a virtual machine. It shares the host's kernel, and it runs the host CPU's instructions directly. So:

- An image containing amd64 binaries runs natively on an amd64 machine.
- The same image on an arm64 machine **does not run natively**. Docker can *emulate* it (with QEMU), which works for a quick test — but it's slow, roughly 5–20× slower for heavy work — and it's not something to run in production.
- If the image was never built for your architecture at all, Docker refuses with an error like:

```
no matching manifest for linux/arm64/v8 in the manifest list
```

That error means: "this image tag has no arm64 version". It's not a broken image — it's a missing variant.

## How to check yours

```bash
# This machine's CPU architecture
uname -m
# x86_64 → amd64.  aarch64 → arm64.

# What architecture is Docker using?
docker version --format '{{.Server.Arch}}'

# What architecture is a running container?
docker exec my-container uname -m

# What architectures does an image support?
docker buildx imagetools inspect nginx:latest
# Look for linux/amd64 and linux/arm64 in the list.
```

## Multi-arch images: one tag, several variants

The fix is a **multi-arch image** (also called a multi-platform image). It's not one image that runs everywhere — it's a *list* (an OCI image index / manifest list) under one tag, pointing at one real image per architecture:

```
myapp:latest
  ├── linux/amd64 → the amd64 image
  └── linux/arm64 → the arm64 image
```

When you `docker pull myapp:latest`, Docker looks at the list and downloads the variant that matches *your* machine. Same tag, right binary, no thinking required. UBI images work exactly like this (see [ubi-reference.md](ubi-reference.md)).

## Building for both: Docker Buildx

`docker buildx build` with `--platform` builds one variant per architecture and pushes them under one tag:

```bash
# Build for both, and push (multi-arch builds normally need --push,
# so the registry can hold all the variants)
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t myregistry.example.com/myapp:1.0 \
  --push .
```

A working example is in [examples/multi-arch/](examples/multi-arch/) — the same tiny Python app from the Docker labs, built for both architectures with a script.

Three things to know:

1. **Your base image must support both architectures too.** If your `FROM` image only exists for amd64, the arm64 build fails. UBI, Python, Node and most official images are multi-arch — check with `docker buildx imagetools inspect <image>` first.
2. **Compiled code must be built per architecture.** Python code is the same on both (the interpreter does the work), but a Go/Rust/C binary must be compiled for each target. Buildx handles this when the Dockerfile is written right — for Go, that usually means building inside the container, not copying a binary built on your laptop.
3. **Test both variants.** Sharing a tag doesn't make the two variants identical. Run each one and check it answers — the test script in the multi-arch example does exactly that, where it can.

## Which one should you pick?

| Situation | Pick |
| --- | --- |
| Your laptop is Intel, your servers are Intel/AMD | **amd64** — the default, everything just works |
| Your laptop is Apple Silicon, your servers are Graviton | **arm64** — and build multi-arch so your Intel teammates aren't left out |
| You deploy to both kinds of machine | **Multi-arch** (`linux/amd64,linux/arm64`) — one tag, both variants |
| You're learning and unsure | Whatever your machine is (`uname -m` tells you). Don't fight it yet. |

## Other architectures you'll see (briefly)

RHEL and UBI also publish images for **s390x** (IBM Z mainframes) and **ppc64le** (IBM Power, little-endian). You almost certainly don't need them — they're there so the same RHEL/UBI story works on those machines too. If you see them in a manifest list, that's why.

## Sources

- Docker multi-arch / Buildx guide (amd64 vs arm64, manifest lists, buildx commands): https://www.launchwithdilip.com/solutions/docker-arm64-amd64-multi-platform-buildx-guide/
- Building images that run on both ARM64 and x64: https://www.c-sharpcorner.com/article/building-docker-images-that-run-on-both-arm64-and-x64
- Docker multi-architecture deep dive (manifest lists, the "no matching manifest" error): https://visuals.darshanraul.me/docker-multiarch
