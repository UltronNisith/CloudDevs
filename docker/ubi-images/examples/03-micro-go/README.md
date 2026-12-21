# Example 03 — UBI Micro + Go (multi-stage build)

**Base:** `registry.access.redhat.com/ubi9/ubi-micro:latest`
**Package manager:** none

## When to use this one

Production apps that are a single finished binary — Go, Rust, C, and similar. You want the smallest possible image, with the least in it that could go wrong.

## The trick: two stages

Micro has no package manager and almost no tools, so you can't install Go or build anything *inside* it. Instead:

1. **Stage 1 (builder):** a full UBI Standard image. Install Go there, compile the app into one static binary.
2. **Stage 2 (Micro):** copy only that one binary in. Nothing else travels.

## Build and run

```bash
docker build -t clouddevs-ubi-micro:1.0 .
docker run -d -p 8000:8000 --name ubi-micro clouddevs-ubi-micro:1.0
curl http://localhost:8000
docker stop ubi-micro && docker rm ubi-micro
```

## What to notice in the Dockerfile

- `CGO_ENABLED=0 go build -o server main.go` — builds a static binary, one file that needs almost nothing else to run. That's what makes Micro possible.
- `COPY --from=builder /build/server /server` — only the finished binary crosses into the Micro image. The Go compiler, the source code, all the build tools stay behind.
- `CMD ["/server"]` is in list form ("exec form"). Micro has almost no shell, so a shell-style command would fail. Always use the list form with Micro.
- There is no `RUN` step in the Micro stage at all. There is nothing to run it with.
- Try `docker exec -it ubi-micro sh` while it's running — you'll see how little is inside. That's the point, and also why you debug Micro apps from the outside (logs), not from inside.
