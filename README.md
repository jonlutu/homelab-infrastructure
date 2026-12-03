# Homelab Infrastructure Reference

[![checks](https://github.com/jonlutu/homelab-infrastructure/actions/workflows/checks.yml/badge.svg)](https://github.com/jonlutu/homelab-infrastructure/actions/workflows/checks.yml)

A vendor-neutral reference for running a **self-hosted AI + general-purpose homelab**: how the pieces fit
together, the configuration patterns that worked, and small, tested scripts for health checks, snapshots and
rebuilds. Everything here is a template: paths, hostnames, IDs and secrets are placeholders or environment variables.

> This repository is a *generalised* extract of operational notes from a personal lab. It deliberately contains
> no diary or experiment logs, no personal data, and no real hostnames, addresses or account identifiers.

## Reference architecture

```
                         ┌──────────────────────────── private overlay network (Tailscale / WireGuard) ───────────────────────────┐
 phone / laptop ────────▶│                                                                                                        │
                         │   edge: pfSense / OPNsense ──VLANs──▶  Proxmox host(s)        AI box (mini-PC, 128 GB unified memory)  │
                         │        DNS overrides, firewall,        ├─ VM / LXC: services   ├─ llama-swap :8080 ─▶ llama-server(s)    │
                         │        WireGuard                       ├─ ZFS storage          ├─ Ollama (optional) :11434              │
                         │                                        └─ PBS backups          ├─ ComfyUI / image + video workers       │
                         │                                                                └─ Podman (quadlet) app containers       │
                         └──────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                                   │                                                              │
                                   └─ NAS (snapshots, offsite copy)                                └─ burst GPU: serverless GPU endpoint + network volume
```

Principles:

1. **Everything listens on loopback**; reachability comes from the overlay network (`tailscale serve`) or a reverse proxy with auth.
2. **One gateway in front of the models** (OpenAI-compatible) so apps never talk to model servers directly.
3. **Rootless containers + systemd user units**; state in a few well-known directories that are backed up.
4. **Pinned versions** (image digests, git commits, release tags) recorded in a manifest and verified by a read-only health check.
5. **Secrets live in mode-600 files outside git**; docs only list *names and paths*, never values.
6. **Paid resources (cloud GPUs) are opt-in** and wrapped by budget limits and explicit confirmation.

## Contents

| Path | What it is |
|---|---|
| [`docs/architecture.md`](docs/architecture.md) | Layers, data flow, ports, failure domains |
| [`docs/hardware.md`](docs/hardware.md) | Hardware classes and what each is good for (e.g. Ryzen AI Max+ 395 128 GB mini-PC) |
| [`docs/llm-serving.md`](docs/llm-serving.md) | llama.cpp + llama-swap + Ollama: context, slots, KV cache, gateway pattern |
| [`docs/networking.md`](docs/networking.md) | pfSense, VLANs, DNS, Tailscale, Proxmox networking |
| [`docs/containers-and-services.md`](docs/containers-and-services.md) | Podman + quadlet + systemd user units |
| [`docs/serverless-gpu.md`](docs/serverless-gpu.md) | Burst GPU pattern: serverless endpoint + network volume |
| [`docs/backups.md`](docs/backups.md) | Backup layers, snapshots, restore tests |
| [`docs/secrets.md`](docs/secrets.md) | How secrets are stored, referenced and rotated |
| [`docs/rebuild-runbook.md`](docs/rebuild-runbook.md) | Order of operations to rebuild a host from scratch |
| [`docs/maintenance-rules.md`](docs/maintenance-rules.md) | Rules for making changes safely (for humans and agents) |
| [`configs/`](configs) | Example llama-swap, systemd, quadlet and Tailscale configs |
| [`scripts/check-all.sh`](scripts/check-all.sh) | Read-only, config-driven health check (PASS/WARN/FAIL) |
| [`scripts/freeze.sh`](scripts/freeze.sh) | Snapshot of repos (git bundles), configs and checksums, no secrets |
| [`scripts/models-manifest.py`](scripts/models-manifest.py) | Build/verify a manifest of model files (size + sha256 from Hugging Face) |
| [`scripts/runpod/`](scripts/runpod) | Helpers for a Runpod network volume (S3 API) and account status |
| [`manifests/`](manifests) | Example version and model manifests |

## Quick start

```bash
cp configs/check.conf.example ~/.config/homelab/check.conf   # edit: services, URLs, disks
bash scripts/check-all.sh                                    # read-only health check
FREEZE_REPOS="$HOME/src/app1 $HOME/src/app2" FREEZE_DIR=/srv/backups bash scripts/freeze.sh
```

## License

MIT, see [`LICENSE`](LICENSE).

## How this was built

Designed, reviewed and operated by Jonathan Lutu. Much of the implementation was written with AI coding agents working under rules I set: they propose, I review and approve, every change runs through CI on a clean machine, and repository access is least-privilege (per-repo deploy keys). Commits made with an agent carry a `Co-Authored-By` line.
