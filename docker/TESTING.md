# Testing the Docker labs on a Linux server (future)

This is the plan for when Saha gives Teddy access to a Linux server. Nothing here has been run on a server yet.

## What Teddy will do, when access is given

1. Copy this repo (or at least the `docker/` folder) onto the server.
2. Run `docker/scripts/test-on-linux-server.sh` from the repo root on that server.
3. Report back, lab by lab, what passed and what failed — with the actual error messages, not a guess.

## What the script checks

| Check | What it proves |
| --- | --- |
| `docker --version` and `docker compose version` | Docker is installed and running |
| Lab 1: build + run + `curl localhost:8000` | An image builds and a container serves traffic |
| Lab 2: the crash app exits, `docker logs` shows the error, then it runs with `-e GREETING=...` | Debugging by logs works |
| Lab 3: `docker compose up`, `curl localhost:8000` shows the API's message | Two containers talk to each other by name |
| Lab 4: visit the counter 3 times, restart, visit again — count continues | The volume keeps data across a restart |
| Lab 5: `docker compose up --scale web=3`, 3 containers listed | Scaling to 3 copies works |
| UBI: build Standard, Minimal and Micro examples, each answers on its port | All three UBI flavours build and run; sizes show Micro smallest, Standard largest |

Every check cleans up after itself (stops containers, removes the test network and volume). It does not delete anything else on the server, and it does not install software.

## What the server needs

- Linux (Ubuntu/Debian preferred), with Docker Engine and Docker Compose installed.
- The user Teddy logs in as must be able to run `docker` without `sudo` (usually: in the `docker` group), or Teddy will say so and stop.
- Ports 8000–8002 free while the test runs.
- Internet access the first time, so Docker can download the `python:3.12-slim` base image.

## If Docker is not installed yet

Teddy will not install it silently. The script stops with a clear message, and Teddy will ask Saha whether to install Docker on that server first (and how — package manager, or Docker's official install script).

## Running it by hand

```bash
cd CloudDevs
bash docker/scripts/test-on-linux-server.sh
```

Exit code `0` = all checks passed. Anything else = look at the `FAIL:` lines in the output.
