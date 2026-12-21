# Lab 1 — Build your first image and run it

**Goal:** take a tiny Python app, pack it into an image, run it as a container, and open it in your browser.

**Time:** about 15 minutes.

## What is in this folder?

- `app.py` — a tiny web app. It just says hello and tells you which container answered. It uses only Python's built-in library, so nothing extra to install.
- `Dockerfile` — the recipe for the image.
- `.dockerignore` — files Docker should not copy into the image (keeps it small and tidy).

## The Dockerfile, line by line

```dockerfile
FROM python:3.12-slim
WORKDIR /app
COPY app.py .
EXPOSE 8000
CMD ["python", "app.py"]
```

In plain words:

1. `FROM python:3.12-slim` — start from a ready-made base that already has Python 3.12. "Slim" just means a smaller version.
2. `WORKDIR /app` — work inside a folder called `/app` in the box.
3. `COPY app.py .` — copy my app file into that folder.
4. `EXPOSE 8000` — a note saying "this app listens on port 8000". It doesn't open the port by itself — you do that when you run it.
5. `CMD ["python", "app.py"]` — when the container starts, run this command.

## Do it

Make sure you are in this folder, then:

```bash
# 1. Build the image. Give it a name and a version tag.
docker build -t clouddevs-hello:1.0 .

# 2. Check it exists
docker images | grep clouddevs-hello

# 3. Run it in the background, opening port 8000
docker run -d -p 8000:8000 --name hello clouddevs-hello:1.0

# 4. Check it is running
docker ps

# 5. Open it
curl http://localhost:8000
# or open http://localhost:8000 in your browser
```

You should see something like:

```
Hello from my first container! I am container a1b2c3d4e5f6
```

That long code is the container's ID — proof your browser reached the container, not your normal computer.

## Try this

```bash
# Run a second copy on a different port — same image, two containers
docker run -d -p 8001:8000 --name hello-2 clouddevs-hello:1.0
curl http://localhost:8001
# Notice the container ID is different. Same recipe, different running copy.
```

## Tidy up

```bash
docker stop hello hello-2
docker rm hello hello-2
# The image stays — you can run it again any time with docker run.
# To delete the image too: docker rmi clouddevs-hello:1.0
```

## If it doesn't work

- **"port is already allocated"** — something else is already using port 8000. Use another port on the left side, e.g. `-p 8002:8000`.
- **"Cannot connect to the Docker daemon"** — Docker isn't running. Start Docker Desktop (or the Docker service on Linux) and try again.
- **The build is slow the first time** — normal. Docker is downloading the Python base image once; next builds reuse it.

## What you just learned

- An **image** is built from a Dockerfile. A **container** is a running image.
- `docker build` makes the image, `docker run` starts a container from it.
- `-p` is how the outside world reaches the app inside.
