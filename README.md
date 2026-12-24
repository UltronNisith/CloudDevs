# CloudDevs

Hands-on DevOps, learned by doing — not by reading slides.

This repo is a practical learning path for DevOps. Each folder is one tool or skill. You open a folder, follow the short hands-on lab inside it, run the commands yourself, and you actually end up with something working.

No long theory first. Learn the idea in plain words, then do it.

## The folders

| Folder | What it is, in plain words | Status |
| --- | --- | --- |
| `docker/` | Pack an app into a box (a container) that runs the same everywhere | ✅ Ready — start here |
| `kubernetes/` | Run lots of those boxes reliably, across many machines | ✅ Ready — after Docker |
| `arch/` | Which RHEL (8 vs 9), which CPU (amd64 vs arm64), and how UBI ties them together | ✅ Ready — read alongside Docker |
| `terraform/` | Write down your cloud setup as code, so you can create it again with one command | ✅ Ready — after Helm and Ansible |
| `helm/` | A tidy way to install and manage apps on Kubernetes | ✅ Ready — after Kubernetes |
| `ansible/` | Set up servers the same way every time, from a file you can read | ✅ Ready — whenever you need to configure a server |
| `cloudformation/` | AWS's own way to write down cloud setup as code | ✅ Ready — after Terraform |
| `linux/` | The commands and habits you need on a Linux server | ✅ Ready — after CloudFormation |
| `windows-powershell/` | The same kind of server work, on Windows with PowerShell | ✅ Ready — after Linux |

## Start here

1. Go to `docker/` and read its README first. It takes about 10 minutes.
2. Do Lab 1: build your first image and run it.
3. Then Labs 2–4: debug it, connect two containers, and save data so it survives a restart.
4. Lab 5 is a short, high-level look at orchestration — just enough for now. We go deep on Kubernetes next.

## What you need

- A computer with Docker installed (Docker Desktop on Windows/Mac, or Docker Engine on Linux).
- A terminal. That's it.
- No cloud account needed for the Docker part.

Check Docker is working:

```bash
docker --version
docker run hello-world
```

If `hello-world` prints a happy message, you're ready.

## How the labs are written

- **Plain words first.** If a word sounds like jargon, it gets explained right there.
- **Copy-paste commands.** Every command you need is in a code block.
- **Try it, then break it.** The debug lab is there on purpose — real DevOps is mostly finding out why something stopped.
- **Small apps, no extra installs.** The example apps use only Python's built-in library, so you don't need to download packages to learn Docker.

## Testing on a real Linux server (later)

The Docker folder has a test script at `docker/scripts/test-on-linux-server.sh`, the Kubernetes folder has one at `kubernetes/scripts/test-on-linux-server.sh`, the Helm folder has one at `helm/scripts/test-on-linux-server.sh`, the Ansible folder has one at `ansible/scripts/test-on-linux-server.sh`, the Terraform folder has one at `terraform/scripts/test-on-linux-server.sh`, the CloudFormation folder has one at `cloudformation/scripts/test-on-linux-server.sh`, the Linux folder has one at `linux/scripts/test-on-linux-server.sh`, and the Windows PowerShell folder has one at `windows-powershell/scripts/test-on-windows.ps1` (run it with `pwsh -File ...` on Windows, or `powershell -File ...` on Windows PowerShell 5.1).

When Saha gives Teddy access to a Linux server in future, Teddy can run those scripts there to check every Docker, Kubernetes, Helm, Ansible, Terraform, CloudFormation and Linux lab end-to-end: build, run, connect, store data, install, upgrade, roll back, set up a server, deploy an app, create cloud resources, run daily commands, clean up. The PowerShell test runs on a Windows machine instead. See `docker/TESTING.md`, `kubernetes/TESTING.md`, `helm/TESTING.md`, `ansible/TESTING.md`, `terraform/TESTING.md`, `cloudformation/TESTING.md`, `linux/TESTING.md` and `windows-powershell/TESTING.md` for exactly what each checks and what it needs.

Nothing here is tested on a server yet — the script is ready and waiting for that access.

## Order of learning

```
Docker → Kubernetes → Helm → Terraform → CloudFormation
        ↘ Linux, PowerShell and Ansible alongside, as you need them
```

Docker first, because Kubernetes is basically "Docker containers, managed at scale". If Docker makes sense, Kubernetes makes a lot more sense.
