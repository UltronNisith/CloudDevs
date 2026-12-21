# Example 02 — UBI Minimal + Python

**Base:** `registry.access.redhat.com/ubi9/ubi-minimal:latest`
**Package manager:** `microdnf` (small)

## When to use this one

Production apps in Python, Node, and similar languages, when you want a smaller and safer image than Standard — but you still need to install a few packages at build time.

## Build and run

```bash
docker build -t clouddevs-ubi-minimal:1.0 .
docker run -d -p 8000:8000 --name ubi-minimal clouddevs-ubi-minimal:1.0
curl http://localhost:8000
docker stop ubi-minimal && docker rm ubi-minimal
```

## What to notice in the Dockerfile

- `microdnf install -y python3.11` — not `dnf`. Using `dnf` here fails with "command not found".
- The package is called `python3.11`, and you run it as `python3.11` too.
- `microdnf clean all` in the same line, for the same reason as `dnf clean all` in Standard.
- Everything else is the same as the Standard example — same app, same port. Only the base and the install command changed. That's the point: compare the image sizes with `docker images | grep ubi`.
