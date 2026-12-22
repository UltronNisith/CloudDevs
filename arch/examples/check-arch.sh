#!/usr/bin/env bash
# Find out where you are: CPU architecture, OS, Docker architecture,
# and what architectures the UBI 9 image supports.
# Run from anywhere:  bash arch/examples/check-arch.sh
# Needs: Docker (for the Docker checks). The uname / os-release parts work without it.
set -u

echo "== This machine =="
echo "CPU architecture (uname -m): $(uname -m)"
echo "  x86_64  = amd64 (Intel/AMD)"
echo "  aarch64 = arm64 (Apple Silicon, AWS Graviton, Ampere)"
echo
if [ -f /etc/os-release ]; then
  echo "OS:"
  grep -E '^(NAME|VERSION_ID|ID)=' /etc/os-release | sed 's/^/  /'
  echo
else
  echo "No /etc/os-release here — this is not a Linux machine (or not RHEL)."
  echo
fi

echo "== Docker =="
if docker --version >/dev/null 2>&1; then
  echo "Docker daemon architecture: $(docker version --format '{{.Server.Arch}}' 2>/dev/null || echo 'unknown')"
  echo
  echo "Architectures in the UBI 9 Standard image:"
  docker buildx imagetools inspect registry.access.redhat.com/ubi9/ubi:latest 2>&1 | grep -E 'Platform|linux/' | sed 's/^/  /' || echo "  (could not inspect — is Docker running and is there internet access?)"
else
  echo "Docker is not installed here — skipping the Docker checks."
fi
