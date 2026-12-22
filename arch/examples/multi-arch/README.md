# Multi-arch example — one image, amd64 and arm64

The same tiny Python app from the Docker labs, built for **both** architectures under one tag.

Python is a good first multi-arch example: the code is identical on both, because the Python interpreter does the work. The only thing that changes is which interpreter binary Docker puts in the image — and Buildx handles that.

## Build it

```bash
# From this folder. This needs a registry to push to for a real
# multi-arch tag — replace the name with your own registry/user.
# (Docker Hub, GHCR, quay.io, or your own registry all work.)

docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t <your-registry>/clouddevs-hello-multiarch:1.0 \
  --push .
```

## Check what you built

```bash
docker buildx imagetools inspect <your-registry>/clouddevs-hello-multiarch:1.0
# You should see linux/amd64 and linux/arm64 in the list.
```

## Run the variant for this machine

```bash
docker run -d -p 8000:8000 --name hello-multi \
  <your-registry>/clouddevs-hello-multiarch:1.0
curl http://localhost:8000
docker exec hello-multi uname -m
docker stop hello-multi && docker rm hello-multi
```

The app prints the container's architecture in its message, so you can see which variant answered.

## If you don't have a registry handy

Build one architecture at a time and load it locally instead:

```bash
# Just this machine's architecture, loaded into local Docker
docker buildx build --platform linux/amd64 --load -t clouddevs-hello-multiarch:amd64 .
docker buildx build --platform linux/arm64 --load -t clouddevs-hello-multiarch:arm64 .
```

`--load` only works with a single platform — that's why real multi-arch publishing uses `--push`.

## What to notice

- The Dockerfile is the same one from Docker Lab 1 (`python:3.12-slim`). Nothing special in it — the multi-arch part is all in the **build command**, not the Dockerfile.
- The base image `python:3.12-slim` is itself multi-arch, so Buildx can pick the right variant for each target. If your base image only existed for amd64, the arm64 build would fail.
- For compiled languages (Go, Rust, C), the build must happen *inside* the container per architecture — don't copy in a binary you built on your laptop, or it will be the wrong architecture for one of the variants.
