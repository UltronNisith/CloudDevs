# UBI Micro + Go: multi-stage build.
# Micro has no package manager, so build in Standard and copy only the binary in.

# Stage 1: build the app (full image, with tools)
FROM registry.access.redhat.com/ubi9/ubi:latest AS builder
RUN dnf install -y golang && dnf clean all
WORKDIR /build
COPY main.go .
# Static binary: one file that needs almost nothing else to run.
RUN CGO_ENABLED=0 go build -o server main.go

# Stage 2: run it (Micro — nothing but the binary)
FROM registry.access.redhat.com/ubi9/ubi-micro:latest
COPY --from=builder /build/server /server
EXPOSE 8000
USER 1001
# Exec form (list) — Micro has almost no shell, so a shell command would fail.
CMD ["/server"]
