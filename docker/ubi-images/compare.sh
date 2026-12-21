#!/usr/bin/env bash
# Compare the three UBI flavours side by side: build all three,
# show their sizes, run each one, check it answers, clean up.
# Run from this folder:  bash compare.sh
set -u
cd "$(dirname "$0")" || exit 1

cleanup() {
  docker rm -f ubi-standard-test ubi-minimal-test ubi-micro-test >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== Building all three UBI examples =="
docker build -t clouddevs-ubi-standard:1.0 examples/01-standard-python || exit 1
docker build -t clouddevs-ubi-minimal:1.0 examples/02-minimal-python || exit 1
docker build -t clouddevs-ubi-micro:1.0 examples/03-micro-go || exit 1
echo
echo "== Sizes (smallest is Micro, largest is Standard) =="
docker images --format '{{.Repository}}:{{.Tag}}  {{.Size}}' | grep clouddevs-ubi
echo
echo "== Running each one =="
docker run -d -p 8101:8000 --name ubi-standard-test clouddevs-ubi-standard:1.0 >/dev/null
docker run -d -p 8102:8000 --name ubi-minimal-test clouddevs-ubi-minimal:1.0 >/dev/null
docker run -d -p 8103:8000 --name ubi-micro-test clouddevs-ubi-micro:1.0 >/dev/null
sleep 3
echo "Standard (port 8101): $(curl -fsS http://localhost:8101 || echo 'NO ANSWER')"
echo "Minimal  (port 8102): $(curl -fsS http://localhost:8102 || echo 'NO ANSWER')"
echo "Micro    (port 8103): $(curl -fsS http://localhost:8103 || echo 'NO ANSWER')"
echo
echo "Done — containers removed by cleanup."
