# Architecture

## Layers

| Layer | Components | Notes |
|---|---|---|
| Edge | pfSense / OPNsense, ISP router in bridge/passthrough where possible | VLANs, DNS overrides, firewall, optional WireGuard |
| Overlay | Tailscale (or WireGuard mesh) | Remote access without opening inbound ports; ACLs by tag |
| Virtualisation | Proxmox VE (VMs + LXC), ZFS | General services, test VMs, Proxmox Backup Server |
| AI node | Mini-PC with large unified memory (see [hardware](hardware.md)) | llama.cpp, llama-swap, Ollama, ComfyUI |
| Containers | Rootless Podman + quadlet | App containers (UI, workflow automation, search) |
| Storage | ZFS datasets, NAS, offsite copy | See [backups](backups.md) |
| Burst compute | Serverless GPU endpoint + network volume | See [serverless-gpu](serverless-gpu.md) |

## Data flow for an LLM request

```
client app ──▶ gateway (OpenAI-compatible, loopback or overlay)
                 ├─ model already loaded?  yes ─▶ proxy request to that llama-server
                 └─ no ─▶ llama-swap stops the idle model, starts the requested one, waits for health, proxies
```

Apps only know the gateway URL and a model *alias* (`fast`, `large`, `embed`). Swapping the underlying model is
a one-line config change.

## Port map (convention, adjust freely)

| Port | Service | Bind |
|---|---|---|
| 8080 | LLM gateway (llama-swap) | 127.0.0.1 |
| 11434 | Ollama (optional) | 127.0.0.1 |
| 8188 | ComfyUI | 127.0.0.1 |
| 3000 | Chat UI | 127.0.0.1 |
| 5678 | Workflow automation | 127.0.0.1 |

Publishing to the overlay network is done per service with `tailscale serve` (see
[`configs/tailscale-serve.example.sh`](../configs/tailscale-serve.example.sh)); nothing binds to `0.0.0.0` unless it must.

## Failure domains

- **AI node down:** chat/automation degrade; Proxmox services unaffected.
- **Overlay down:** local LAN access still works; remote access lost.
- **Serverless GPU unavailable:** apps fall back to local (slower, free) generation; they never fall back from free to paid on their own.
- **Disk full on the AI node:** models and caches are the usual cause; the health check alerts at 85 % / 93 %.

## Design choices worth copying

- Keep **large mutable data** (models, caches, generated media) on a separate volume/dataset from the OS so rebuilds don't touch it.
- Treat the **health check as the contract**: if a thing matters, `check-all.sh` verifies it read-only.
- **Record pins** (git SHAs, image digests) in a manifest; upgrades are explicit and tested on a copy first.
