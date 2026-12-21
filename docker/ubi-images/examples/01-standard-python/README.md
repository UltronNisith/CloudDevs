# Example 01 — UBI Standard + Python

**Base:** `registry.access.redhat.com/ubi9/ubi:latest`
**Package manager:** `dnf` (full)

## When to use this one

Learning, experimenting, or any time you want the normal tools available — `dnf`, `bash`, `curl`, and friends — so you can install things and debug inside the container.

## Build and run

```bash
docker build -t clouddevs-ubi-standard:1.0 .
docker run -d -p 8000:8000 --name ubi-standard clouddevs-ubi-standard:1.0
curl http://localhost:8000
docker stop ubi-standard && docker rm ubi-standard
```

## What to notice in the Dockerfile

- `dnf install -y python3` — the full package manager, like on a RHEL server.
- `dnf clean all` in the same line — deletes the package lists so the image stays smaller.
- `USER 1001` — don't run as root unless you have a reason to.
