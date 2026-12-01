# Rebuild runbook (order of operations)

Goal: from a clean OS install to a verified AI node. Each step ends with a **Test**; do not continue on FAIL.

## 0. Prerequisites
- Latest freeze snapshot (`scripts/freeze.sh`) and the offsite backup reachable.
- Secrets restored to `~/.config/homelab/` (mode 600). See [secrets](secrets.md).

## 1. Base OS
- Install a current Linux (Fedora/Ubuntu LTS). Create the service user; `sudo loginctl enable-linger $USER`.
- Install: `git curl jq rsync podman`, GPU stack (ROCm or Vulkan drivers; CUDA for NVIDIA).
- Test: `podman info | head`, `rocm-smi` / `vulkaninfo --summary` / `nvidia-smi`.

## 2. Network
- Join the overlay: `sudo tailscale up --ssh --advertise-tags=tag:ai` (tags must be allowed by your ACL).
- Test: `tailscale status`; `tailscale ping <peer>`.

## 3. Storage layout
- Mount the data volume at `/srv`; create `/srv/{models,apps,backups}`.
- Test: `df -h /srv`.

## 4. llama.cpp + llama-swap
- Build or download a **pinned** llama.cpp release; install `llama-server` on `PATH`.
- Install llama-swap, copy `configs/llama-swap.example.yaml` to `~/.config/llama-swap/config.yaml`, edit model paths.
- Download models (see `manifests/models.example.json`, verify with `python3 scripts/models-manifest.py check`).
- Install `configs/systemd/llm-gateway.service.example`.
- Test: `curl -s http://127.0.0.1:8080/v1/models | jq '.data[].id'`, then a 1-token completion per alias.

## 5. App containers
- Copy quadlet files, `systemctl --user daemon-reload`, start, check logs.
- Test: HTTP 200 on each loopback port; publish with `tailscale serve` and open from another device.

## 6. Media workers (optional)
- ComfyUI at a pinned commit in a venv; models under `/srv/models`.
- Test: `curl -s http://127.0.0.1:8188/system_stats | jq .system`.

## 7. Backups
- Install the backup service/timer; run once by hand; confirm the status file.
- Test: restore one file to a temp dir and diff.

## 8. Health check and freeze
- `bash scripts/check-all.sh` → `SUMMARY` with **0 FAIL**.
- `bash scripts/freeze.sh` → last line `FREEZE OK`.
