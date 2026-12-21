# Lab 4 — Storage: volumes and mounting

**Goal:** understand why a container forgets everything when it stops — and how to make it remember.

**Time:** about 20 minutes.

## The big idea, in plain words

A container's own files are **temporary by design**. Delete the container, and anything it wrote inside itself is gone. That's fine for the app code (the image has a fresh copy), but terrible for data — a visit counter, uploaded files, a database.

Docker gives you two ways to keep data outside the container, so it survives:

| Way | Plain words | Best for |
| --- | --- | --- |
| **Named volume** | A storage box Docker manages for you. You just give it a name. | Databases, counters, anything the app owns |
| **Bind mount** | Share one of *your* folders into the container. Both sides see the same files. | Editing code live, sharing config files in |

Think: volume = Docker's cupboard. Bind mount = your desk drawer, shared with the container.

## What is in this folder?

- `app.py` — a counter. Every visit adds 1 and saves the number to `/data/count.txt`.
- `Dockerfile` — the recipe.
- `docker-compose.yml` — starts the app with a named volume called `counter-data` attached at `/data`.

## Do it — first, without storage (see the problem)

```bash
cd ../01-build-and-run
# (just to remind yourself: Lab 1's app keeps nothing — restart it and it starts fresh)
```

Now with storage:

```bash
cd ../04-storage

# 1. Start the counter app
docker compose up --build -d

# 2. Visit it a few times
curl http://localhost:8000
curl http://localhost:8000
curl http://localhost:8000
# You should see the count go 1, 2, 3...

# 3. Stop and remove the container — the scary part
docker compose down

# 4. Start it again
docker compose up -d
curl http://localhost:8000
# The count continues from 4 — the data survived, because it lived in the volume, not in the container.
```

## Where is the data, really?

```bash
docker volume ls
# You should see a volume named like 04-storage_counter-data

docker volume inspect 04-storage_counter-data
# Shows where Docker keeps it on your computer. You don't normally need to go there.
```

To wipe it on purpose (start the counter from zero again):

```bash
docker compose down -v
# The -v also deletes the volume. Use it only when you mean it.
docker compose up -d
curl http://localhost:8000   # back to 1
```

## Bind mount — share your folder in

This is how developers edit code without rebuilding the image every time:

```bash
# From this folder, run the Lab 1 app with your current folder shared in:
docker run -d -p 8000:8000 --name hello-bind \
  -v "$PWD:/app" clouddevs-hello:1.0
# Now edit app.py on your computer — the container sees the change.
# (You still need to restart the app inside for Python to pick it up.)

docker stop hello-bind && docker rm hello-bind
```

`-v "$PWD:/app"` means: "my current folder ↔ `/app` inside the container".

## Which one should I use?

- **Data the app creates** (database, uploads, counter) → **named volume**.
- **Files you want to edit or share** (code, config) → **bind mount**.
- **Nothing important** → no storage at all. Let the container forget.

## Tidy up

```bash
docker compose down -v
```

## What you just learned

- Containers forget their own files when deleted. That's by design.
- A **named volume** keeps data safe across restarts.
- A **bind mount** shares one of your folders into a container.
- `docker compose down -v` deletes the volume too — only when you want a fresh start.
