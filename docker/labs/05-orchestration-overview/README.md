# Lab 5 — Orchestration, high level only

**Goal:** understand what "orchestration" means, and why Kubernetes exists — without going deep yet. We go deep on Kubernetes next.

**Time:** about 10 minutes. Reading only, plus one small experiment.

## The problem Docker alone doesn't solve

So far you've run containers on **one** computer, one at a time, by hand.

Now imagine a real app:

- 1,000 people visit at once — one container can't cope.
- That container crashes at 3am — who restarts it?
- You want to update the app — without taking the website down.
- One server dies — where do its containers go?

Doing all of that by hand, with `docker run` commands, doesn't scale. You need a **manager**.

## Orchestration, in plain words

An **orchestrator** is a manager for containers. You tell it what you *want*, and it keeps making it true:

- **"I want 3 copies of the web app running"** → it starts 3, and if one dies, it starts a replacement.
- **"Spread them across my servers"** → it picks where each one runs.
- **"Update to version 2, without downtime"** → it replaces them one at a time, checking each new one works before removing the old one.
- **"If traffic doubles, add more copies"** → it scales up (and back down later).

You describe the *desired state*. The orchestrator does the work of keeping reality matching it.

## The three levels

| Tool | Plain words | When to use it |
| --- | --- | --- |
| **Docker Compose** (Labs 3–4) | Start a small team of containers on one computer, from one file | Learning, local development, small projects |
| **Docker Swarm** | Docker's own built-in manager for several computers | Simple multi-machine setups; rarely the first choice today |
| **Kubernetes (K8s)** | The industry-standard manager — many computers, automatic healing, scaling, updates | Real production, and what we'll learn next |

Kubernetes is the one employers ask for, and the one we'll spend the most time on. Compose taught you the ideas (services, networks, volumes). Kubernetes uses the same ideas, at a bigger scale, with fancier names.

## Try it — a tiny taste of "desired state"

This folder has a Compose file that asks for 3 copies of the Lab 1 hello app:

```bash
# 1. Start 3 copies
docker compose up --build -d --scale web=3

# 2. See them
docker compose ps
# 3 web containers, all running the same image.

# 3. Kill one on purpose — then look again
docker kill $(docker compose ps -q web | head -n 1)
docker compose ps
# Compose on its own does NOT restart it (that's the limit of Compose).
# Kubernetes would. That's the difference, and the reason we're learning it next.

# 4. Tidy up
docker compose down
```

That last step is the whole point: Compose can *start* 3 copies, but it doesn't *watch over* them. An orchestrator does.

## Words you'll meet in Kubernetes (a head start)

| Kubernetes word | Plain meaning |
| --- | --- |
| **Pod** | One or more containers that belong together, running as a unit |
| **Deployment** | "I want 3 copies of this app, keep it that way" — the desired state, written down |
| **Service** | A stable address for your app, so visitors don't need to know which copy answers |
| **Node** | One computer in the cluster |
| **Cluster** | The whole team of computers, managed together |

You don't need to memorise these now. They'll make sense when we build them.

## What you just learned

- Orchestration = a manager that keeps your containers running the way you asked.
- Compose is great for one computer. Kubernetes is for many computers, with self-healing and scaling.
- Next: `../kubernetes/` — we build a real cluster setup, step by step.
