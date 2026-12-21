# Lab 3 — Networking: expose a port, and connect two containers

**Goal:** run two containers — a web page and a small data service — and get them talking to each other.

**Time:** about 20 minutes.

## The big idea, in plain words

- A container is like a small house. By default it has no door to the outside world.
- `-p 8000:8000` opens a door: "anyone knocking on my computer's port 8000 gets sent to the container's port 8000".
- Two containers on the same Docker network can talk to each other **by name**. The web container can reach the data container at `http://api:5000` — no IP addresses to remember.

Important trap: **inside a container, `localhost` means that container itself**, not your computer and not the other container. So the web app must call `api`, not `localhost`, to reach its partner.

## What is in this folder?

- `docker-compose.yml` — one file that starts both containers together, on the same network, with the right names.
- `web/app.py` + `web/Dockerfile` — the web page. It asks the API for a message and shows it.
- `api/app.py` + `api/Dockerfile` — the data service. It just answers with a short message.

Docker Compose is a helper that comes with Docker: instead of long `docker run` commands, you write what you want in a file and run `docker compose up`.

## Do it

```bash
# 1. Start both containers together
docker compose up --build -d

# 2. Check both are running
docker compose ps

# 3. Open the web page
curl http://localhost:8000
# or open http://localhost:8000 in your browser
```

You should see the web page showing a message it fetched from the API container.

## See the connection working

```bash
# What did the web container say?
docker compose logs web

# What did the API container say?
docker compose logs api

# Step inside the web container and call the API by name
docker compose exec web sh
# inside:  wget -qO- http://api:5000
# (or: python -c "import urllib.request; print(urllib.request.urlopen('http://api:5000').read())")
# then: exit
```

That `http://api:5000` works because Compose put both containers on one network and gave the API container the name `api`.

## Try this — break the name, see the error

In `web/app.py`, the API address is `http://api:5000`. If you changed it to `http://localhost:5000`, the web container would look for an API **inside itself**, find nothing, and fail. That's the most common networking mistake in Docker — now you know what it looks like.

## Tidy up

```bash
docker compose down
# This stops both containers and removes the network it made.
```

## The manual way (good to know, not required)

Compose is just a shortcut. The same thing by hand would be:

```bash
docker network create clouddevs-net
docker run -d --name api --network clouddevs-net api-image
docker run -d --name web --network clouddevs-net -p 8000:8000 web-image
```

Same idea: one shared network, containers talk by name.

## What you just learned

- `-p` exposes a container to your computer. Without it, the app runs but you can't reach it.
- Containers on the same network talk to each other by **container/service name**, not by IP.
- `localhost` inside a container means that container only.
- Docker Compose starts a small team of containers from one file.
