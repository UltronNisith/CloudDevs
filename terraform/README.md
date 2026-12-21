# Terraform

**Status:** coming next — after Docker and Kubernetes.

## Terraform in one sentence

Terraform lets you write down your cloud setup — servers, networks, databases — as code, in a file. Then one command creates all of it, exactly as written. Run it again, and it changes only what changed.

Think of it like a shopping list for the cloud: instead of clicking around a console and hoping you remember what you made, the list *is* the setup, and anyone can re-create it from the list.

## What this folder will cover

- What "infrastructure as code" means, in plain words
- Your first setup: a small piece of AWS cloud, written in a `.tf` file
- `terraform init`, `plan`, `apply`, `destroy` — the four commands that do everything
- Variables and outputs, so the same code works for dev and for real use
- State: Terraform's notebook that remembers what it already built
- A hands-on lab, in the same style as the Docker labs

## Why after Kubernetes?

Docker teaches you containers. Kubernetes teaches you how to run them at scale. Terraform teaches you how to create the cloud those things run on. That order means each step builds on the last one.
