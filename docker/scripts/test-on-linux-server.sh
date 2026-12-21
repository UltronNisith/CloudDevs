#!/usr/bin/env bash
# Test every Docker lab end-to-end on a Linux server.
# Run from the CloudDevs repo root:  bash docker/scripts/test-on-linux-server.sh
# Safe by design: only touches containers, networks and volumes it creates itself,
# and cleans them up at the end. Does not install software.
set -u
cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

ok()   { echo "PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { # check "name" command...
  local name="$1"; shift
  if "$@" >/tmp/clouddevs-test.log 2>&1; then ok "$name"; else bad "$name (see /tmp/clouddevs-test.log)"; fi
}

cleanup() {
  docker compose -f docker/labs/03-networking/docker-compose.yml down >/dev/null 2>&1 || true
  docker compose -f docker/labs/04-storage/docker-compose.yml down -v >/dev/null 2>&1 || true
  docker compose -f docker/labs/05-orchestration-overview/docker-compose.yml down >/dev/null 2>&1 || true
  docker rm -f hello crashy hello-test ubi-standard-test ubi-minimal-test ubi-micro-test >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== CloudDevs Docker labs — Linux server test =="
echo "Repo: $PWD"
echo

# --- Prerequisites ---
if docker --version >/dev/null 2>&1; then ok "docker is installed ($(docker --version))"; else bad "docker is not installed or not on PATH"; exit 1; fi
if docker compose version >/dev/null 2>&1; then ok "docker compose is available"; else bad "docker compose is not available"; exit 1; fi
if docker info >/dev/null 2>&1; then ok "docker daemon is reachable"; else bad "cannot reach docker daemon (is Docker running? is this user in the docker group?)"; exit 1; fi
echo

# --- Lab 1: build and run ---
echo "-- Lab 1: build and run --"
check "Lab 1 builds" docker build -t clouddevs-hello:1.0 docker/labs/01-build-and-run
docker run -d -p 8000:8000 --name hello-test clouddevs-hello:1.0 >/dev/null 2>&1
sleep 2
if curl -fsS http://localhost:8000 | grep -q "Hello from my first container"; then ok "Lab 1 serves on localhost:8000"; else bad "Lab 1 did not answer on localhost:8000"; fi
docker rm -f hello-test >/dev/null 2>&1
echo

# --- Lab 2: debug ---
echo "-- Lab 2: debug --"
check "Lab 2 builds" docker build -t clouddevs-crash:1.0 docker/labs/02-debug
docker run --name crashy clouddevs-crash:1.0 >/dev/null 2>&1 || true
if docker logs crashy 2>&1 | grep -q "GREETING is not set"; then ok "Lab 2 crash app explains itself in logs"; else bad "Lab 2 logs did not show the expected error"; fi
docker rm -f crashy >/dev/null 2>&1
docker run -d --name crashy -e GREETING="hello" clouddevs-crash:1.0 >/dev/null 2>&1
sleep 1
if docker ps --format '{{.Names}}' | grep -qx crashy; then ok "Lab 2 fixed app stays running with -e GREETING"; else bad "Lab 2 fixed app did not stay running"; fi
docker rm -f crashy >/dev/null 2>&1
echo

# --- Lab 3: networking ---
echo "-- Lab 3: networking --"
(cd docker/labs/03-networking && docker compose up --build -d >/dev/null 2>&1)
sleep 3
if curl -fsS http://localhost:8000 | grep -q "Hello from the API container"; then ok "Lab 3 web reaches api by name"; else bad "Lab 3 web did not show the API message"; fi
(cd docker/labs/03-networking && docker compose down >/dev/null 2>&1)
echo

# --- Lab 4: storage ---
echo "-- Lab 4: storage --"
(cd docker/labs/04-storage && docker compose up --build -d >/dev/null 2>&1)
sleep 2
curl -fsS http://localhost:8000 >/dev/null 2>&1
curl -fsS http://localhost:8000 >/dev/null 2>&1
THIRD=$(curl -fsS http://localhost:8000)
(cd docker/labs/04-storage && docker compose down >/dev/null 2>&1)
(cd docker/labs/04-storage && docker compose up -d >/dev/null 2>&1)
sleep 2
FOURTH=$(curl -fsS http://localhost:8000)
if echo "$THIRD" | grep -q "visitor number 3" && echo "$FOURTH" | grep -q "visitor number 4"; then
  ok "Lab 4 counter survives a restart (3 -> 4)"
else
  bad "Lab 4 counter did not survive restart (got: '$THIRD' then '$FOURTH')"
fi
(cd docker/labs/04-storage && docker compose down -v >/dev/null 2>&1)
echo

# --- Lab 5: orchestration overview ---
echo "-- Lab 5: orchestration overview --"
(cd docker/labs/05-orchestration-overview && docker compose up --build -d --scale web=3 >/dev/null 2>&1)
sleep 2
COUNT=$(docker compose -f docker/labs/05-orchestration-overview/docker-compose.yml ps -q web | wc -l)
if [ "$COUNT" -eq 3 ]; then ok "Lab 5 scales to 3 web containers"; else bad "Lab 5 expected 3 web containers, got $COUNT"; fi
(cd docker/labs/05-orchestration-overview && docker compose down >/dev/null 2>&1)
echo

# --- UBI images: standard, minimal, micro ---
echo "-- UBI images --"
check "UBI Standard builds" docker build -t clouddevs-ubi-standard:1.0 docker/ubi-images/examples/01-standard-python
check "UBI Minimal builds" docker build -t clouddevs-ubi-minimal:1.0 docker/ubi-images/examples/02-minimal-python
check "UBI Micro builds" docker build -t clouddevs-ubi-micro:1.0 docker/ubi-images/examples/03-micro-go
docker run -d -p 8101:8000 --name ubi-standard-test clouddevs-ubi-standard:1.0 >/dev/null 2>&1
docker run -d -p 8102:8000 --name ubi-minimal-test clouddevs-ubi-minimal:1.0 >/dev/null 2>&1
docker run -d -p 8103:8000 --name ubi-micro-test clouddevs-ubi-micro:1.0 >/dev/null 2>&1
sleep 3
if curl -fsS http://localhost:8101 | grep -q "Hello from UBI Standard"; then ok "UBI Standard serves on localhost:8101"; else bad "UBI Standard did not answer on localhost:8101"; fi
if curl -fsS http://localhost:8102 | grep -q "Hello from UBI Minimal"; then ok "UBI Minimal serves on localhost:8102"; else bad "UBI Minimal did not answer on localhost:8102"; fi
if curl -fsS http://localhost:8103 | grep -q "Hello from UBI Micro"; then ok "UBI Micro serves on localhost:8103"; else bad "UBI Micro did not answer on localhost:8103"; fi
docker rm -f ubi-standard-test ubi-minimal-test ubi-micro-test >/dev/null 2>&1
echo

echo "== Result: $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
