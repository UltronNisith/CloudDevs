# Lab 5 — Deploy a web app: put it all together

**Goal:** use everything from Labs 1–4 to deploy a real app — copy the code to the machine, start it, check it answers on port 8000, and prove a second run changes nothing.

**Time:** about 25 minutes.

## The big idea, in plain words

This is the lab the first four were building towards. Deploying an app is not one clever trick — it is the same few moves, in order:

1. **Copy the code** onto the machine (`copy` module, like Lab 2).
2. **Write its settings** from a template (`template` module, like Lab 3).
3. **Start it** — but only if it is not already running.
4. **Check it answers** (`uri` module — Ansible's way of doing a `curl`).

Step 3 is the interesting one. "Start the app" is not idempotent by itself — run it twice and you get two copies of the app fighting over the same port. So the playbook checks first: it asks the port "are you answering?" and only starts the app when the answer is no. That check-then-act pattern is how you make *any* non-idempotent step safe to re-run, and it is the same shape as a handler: do the work only when the state says it is needed.

The app itself is the same hello app from the Docker and Kubernetes labs, trimmed to one file: it answers `Hello from Ansible!` on port 8000. It uses only Python's built-in library, so there is nothing to install.

## What is in this folder?

- `playbook.yml` — the deploy playbook: copy the app, write its settings file, check if it is already answering, start it only if it is not, wait for the port, then check the greeting.
- `files/app.py` — the hello app. It reads its greeting from a `greeting.txt` settings file in the same folder (written by the template task), so changing a variable and re-running changes what the app says — after a restart.
- `templates/greeting.txt.j2` — the settings file, filled in from the `greeting` variable.

## Do it

Run everything from the `ansible/` folder:

```bash
cd ansible
```

### 1. Dry run first

```bash
ansible-playbook labs/05-deploy-a-web-app/playbook.yml --check
```

The dry run shows what would change: the app folder, the code, the settings file. The "start the app" task will be skipped in a dry run, because it only runs when the check says the app is *not* answering — and a dry run cannot know that for sure.

### 2. Deploy it

```bash
ansible-playbook labs/05-deploy-a-web-app/playbook.yml
curl http://localhost:8000
```

You should see `Hello from Ansible! I am ...` — the greeting from `group_vars/all.yml`, filled into the settings file by the template. Check what is running:

```bash
cat /tmp/clouddevs-ansible/app/app.pid
ps -p $(cat /tmp/clouddevs-ansible/app/app.pid)
```

The playbook saved the app's process number in `app.pid`, so the tidy-up knows what to stop.

### 3. Run it again — nothing should change

```bash
ansible-playbook labs/05-deploy-a-web-app/playbook.yml
curl http://localhost:8000
```

`changed=0` — and, more importantly, still only **one** app running:

```bash
ps -p $(cat /tmp/clouddevs-ansible/app/app.pid)
```

The check-then-act step saw the app already answering and skipped the start. This is the deployment version of Lab 2's idempotency: re-running a deploy must never start a second copy of the app.

### 4. Change the greeting and redeploy

```bash
ansible-playbook labs/05-deploy-a-web-app/playbook.yml -e 'greeting="Hello again from Ansible!"'
```

The settings file changed — but the app reads its settings when it *starts*, so the old app is still saying the old greeting. Restart it the way the tidy-up does (stop, then run the playbook again), and the new greeting appears:

```bash
kill $(cat /tmp/clouddevs-ansible/app/app.pid)
ansible-playbook labs/05-deploy-a-web-app/playbook.yml
curl http://localhost:8000
```

That stop-then-deploy step is exactly what a handler does in a real setup: Lab 4's handler restarts the program when its config changes. Here you did it by hand so you can see the moving parts; in a real role, the template task would `notify:` a handler that restarts the app for you.

## Tidy up

```bash
kill $(cat /tmp/clouddevs-ansible/app/app.pid) 2>/dev/null || true
rm -rf /tmp/clouddevs-ansible
```

## What you just learned

- Deploying is copy the code, write the settings from a template, start it, check it answers — the same moves from Labs 2–4, in order.
- **Check-then-act** makes a non-idempotent step (starting a program) safe to re-run: only start it when the check says it is not already running.
- `uri` is Ansible's built-in `curl`: it asks a web address and tells you the status code and the body.
- An app reads its settings at startup, so changing a settings file means restarting the app — which is what handlers (Lab 4) automate.

## Where to go from here

- Point the inventory at a real server (`inventory.ini`, Lab 1) and run Lab 5 against it — the playbook does not change, only the inventory does.
- Turn Lab 5 into a role, like Lab 4's `greeting` role, so any playbook can deploy the app by name.
- Then Terraform (`../terraform/`): it creates the servers that Ansible sets up.
