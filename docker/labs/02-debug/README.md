# Lab 2 — Debug: when a container stops, find out why

**Goal:** learn the three places to look when something breaks — logs, the list of containers, and a look inside.

**Time:** about 15 minutes.

## The golden rule

> A container that stops is not a mystery. It almost always left a message. Read the message first.

## Practice 1 — A container that exits straight away

This folder has a small app that refuses to start unless you give it a setting. Run it without the setting and watch it fail — on purpose.

```bash
# 1. Build it
docker build -t clouddevs-crash:1.0 .

# 2. Run it (no setting given — it will fail)
docker run --name crashy clouddevs-crash:1.0

# 3. It is not in docker ps, because it already stopped. Look at ALL containers:
docker ps -a
# You should see crashy with status "Exited (1)"
```

Now read what it said before it died:

```bash
docker logs crashy
```

You should see:

```
ERROR: GREETING is not set. I need a GREETING to start.
```

That's the whole debug: the app told you exactly what was missing.

Fix it by passing the setting in:

```bash
docker rm crashy
docker run -d --name crashy -e GREETING="Hello from the fixed container" clouddevs-crash:1.0
docker logs crashy
docker ps   # now it stays up
docker stop crashy && docker rm crashy
```

`-e GREETING=...` means "set this setting (environment variable) inside the container".

## Practice 2 — Look inside a healthy container

Use the Lab 1 app for this:

```bash
cd ../01-build-and-run
docker build -t clouddevs-hello:1.0 .
docker run -d -p 8000:8000 --name hello clouddevs-hello:1.0

# Step inside it — like opening the box while it runs
docker exec -it hello sh

# Now you are inside. Try these, then type exit:
ls /app
cat /app/app.py
ps aux
exit
```

`docker exec -it <name> sh` is your "open the box" command. If `sh` doesn't work in some images, try `bash`.

## Practice 3 — Check what a container is really doing

```bash
docker inspect hello     # everything Docker knows: ports, settings, folders
docker stats hello       # live CPU and memory use (Ctrl+C to leave)
docker top hello         # which processes are running inside
docker stop hello && docker rm hello
```

You rarely need `inspect` in full — but when a port or a setting looks wrong, it settles the argument.

## Common problems — quick table

| What you see | Most likely cause | First thing to try |
| --- | --- | --- |
| `Exited (1)` straight away | The app crashed on start | `docker logs <name>` |
| `port is already allocated` | That port is already in use on your computer | Use a different left-side port, e.g. `-p 8002:8000` |
| Browser says "can't connect" but `docker ps` shows it running | You forgot `-p`, or used the wrong port | Check `docker ps` — the PORTS column shows the mapping |
| `Cannot connect to the Docker daemon` | Docker isn't running | Start Docker Desktop / the Docker service |
| `exec: "bash": not found` | That image only has `sh` | Use `docker exec -it <name> sh` |
| Container runs, but the page is old | You rebuilt the image but ran the old one | `docker rm` the old container, `docker run` again |

## What you just learned

- `docker ps -a` shows stopped containers too. `docker ps` alone only shows running ones.
- `docker logs` is always the first place to look.
- `docker exec -it` lets you step inside a running container.
- Exit code `1` means "the app itself failed". Exit code `0` means "it finished cleanly".
