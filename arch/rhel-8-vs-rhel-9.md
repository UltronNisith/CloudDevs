# RHEL 8 vs RHEL 9

## RHEL in one sentence

RHEL — Red Hat Enterprise Linux — is the Linux that runs a huge number of company servers. A new major version comes out about every 3 years, and each one is supported for about 10 years: 5 years of full support (new features and fixes), then 5 years of maintenance (security and critical fixes only).

The **major** version (8, 9, 10) is the big deal. The **minor** version (9.4, 9.5…) is just a regular update inside it. You update from 9.4 to 9.5 with a normal update. You do **not** update from 8 to 9 that way — that's a migration, done with a reinstall or Red Hat's `leapp` tool.

## At a glance

| | RHEL 8 | RHEL 9 |
| --- | --- | --- |
| Released | 7 May 2019 | 17 May 2022 |
| Based on | Fedora 28 | Fedora 34 |
| Kernel | 4.18 | 5.14 |
| glibc | 2.28 | 2.34 |
| systemd | 239 | 252 |
| Bash | 4.4 | 5.1 |
| Default Python (`python3`) | 3.6 | 3.9 |
| OpenSSL | 1.1.1 | 3.0 (at release; later minor releases update it) |
| Package manager | `dnf` | `dnf` |
| Container tools | Podman 3.x (later 4.x) | Podman 4.x, Quadlet |
| cgroups | v1 by default | v2 by default |
| x86-64 CPU baseline | original x86-64 | x86-64-v2 (very old CPUs are left behind) |
| Full support ends | 31 May 2024 — already over | 31 May 2027 |
| Maintenance ends (support ends) | 31 May 2029 | 31 May 2032 |
| Last minor release | 8.10 — the final one | New minor releases roughly every 6 months until 2027 |

RHEL 10 (May 2025, kernel 6.12, Python 3.12) is the newest release, but RHEL 9 is still the version most company fleets run. This page focuses on 8 vs 9 because that's the pair you'll actually meet.

## What actually changed — the parts that bite

### 1. Python: 3.6 → 3.9 (and what "default" means)

- **RHEL 8:** `python3` is not even installed by default — you install it, and you get Python 3.6. Newer Pythons (3.8, 3.9, 3.11, 3.12) exist as separate versioned packages (`python3.11`, `python3.12`) or module streams, but the plain `python3` stays 3.6.
- **RHEL 9:** `python3` is Python 3.9, and newer versions are again available as versioned packages (`python3.11`, `python3.12`).

Why it matters: a script that works on RHEL 9's Python 3.9 can fail on RHEL 8's 3.6 — newer language features simply don't exist there. In containers, this is why the UBI examples install `python3.11` by name instead of trusting the default.

### 2. Security: OpenSSL 1.1.1 → 3.0, and stricter defaults

RHEL 9 moved to OpenSSL 3.0, with stricter cryptography defaults. Old, weak algorithms that RHEL 8 still allowed may be refused on RHEL 9. If an old app suddenly can't connect over TLS after moving to RHEL 9, this is the first place to look.

RHEL 9 also added tools like `fapolicyd` (only approved programs may run) and Keylime (checking a machine hasn't been tampered with). You don't need to learn them now — just know RHEL 9 is stricter by default.

### 3. Containers: Podman 3 → Podman 4, cgroups v2

- Both RHEL 8 and 9 use **Podman** (plus Buildah and Skopeo) instead of the Docker daemon. Podman runs containers without a central daemon, and can run them rootless (as a normal user).
- RHEL 9 ships Podman 4, with Quadlet — a way to describe containers as systemd services — and better rootless support.
- RHEL 9 defaults to **cgroups v2**, the newer way the kernel limits a container's CPU and memory. RHEL 8 defaults to v1. Most apps don't notice, but container tools and monitoring do.

### 4. The kernel: 4.18 → 5.14

A newer kernel means newer hardware works (newer Intel/AMD chips, newer network cards) and newer kernel features are available (better eBPF, io_uring, and so on). For most apps this is invisible — it matters most when you're buying new servers or using new hardware features.

### 5. The CPU baseline: x86-64-v2

RHEL 9 requires x86-64-v2 — a set of CPU features that any CPU from roughly the last 15 years has. Practically, this only bites very old hardware or very old virtual machines. If you're on a modern cloud instance, ignore it.

## Which one should you use?

| Situation | Pick |
| --- | --- |
| New server, new project, learning | **RHEL 9** — it's the current version, fully supported |
| An existing RHEL 8 server that works | Stay on 8 for now, but **plan the move** — full support already ended in May 2024, and all support ends May 2029 |
| Writing a container image | Pick the matching UBI — UBI 9 for new work (see [ubi-reference.md](ubi-reference.md)) |
| Something that only works on RHEL 8 | Keep it on 8, but write down *why* — that's the migration work, later |

The rule of thumb: **don't start anything new on RHEL 8.** It's in maintenance. New work starts on 9.

## How to tell which one you're on

```bash
cat /etc/os-release
# Look for: VERSION_ID="9.5"  (or "8.10")

uname -r
# 5.14.0-...el9... means RHEL 9. 4.18.0-...el8... means RHEL 8.
# The "el9" / "el8" in the middle is the giveaway.
```

## Sources

- RHEL 8 vs 9 vs 10 comparison table (release dates, lifecycle, kernel, Python): https://computingforgeeks.com/rhel-8-vs-rhel-9-comparison-table/
- RHEL version comparison, 6–10 (lifecycle, kernel, Podman, cgroups): https://linuxprofessional.ie/article.php?slug=rhel-version-comparison-6-7-8-9-10-differences
- Lifecycle dates are Red Hat's published support policy: 10 years per major release, 5 years full support + 5 years maintenance.
