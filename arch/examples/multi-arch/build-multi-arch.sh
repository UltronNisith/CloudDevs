#!/usr/bin/env bash
# Build the multi-arch example for amd64 + arm64 and push it under one tag.
# Usage:  bash build-multi-arch.sh <your-registry>/clouddevs-hello-multiarch:1.0
# Example: bash build-multi-arch.sh docker.io/ultronnisith/clouddevs-hello-multiarch:1.0
# Needs: Docker with buildx, and a login to the registry you push to.
set -u
cd "$(dirname "$0")" || exit 1

if [ $# -ne 1 ]; then
  echo "Usage: bash build-multi-arch.sh <registry>/<name>:<tag>"
  echo "Example: bash build-multi-arch.sh docker.io/ultronnisith/clouddevs-hello-multiarch:1.0"
  exit 1
fi

IMAGE="$1"
echo "Building $IMAGE for linux/amd64,linux/arm64 ..."
docker buildx build --platform linux/amd64,linux/arm64 -t "$IMAGE" --push .
echo
echo "Checking the result:"
docker buildx imagetools inspect "$IMAGE"
