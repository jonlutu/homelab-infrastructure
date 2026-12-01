# Hardware classes

Roles, not products. Pick the class that matches the workload.

| Class | Example | Good for | Watch out for |
|---|---|---|---|
| **Unified-memory mini-PC** | AMD Ryzen AI Max+ 395 ("Strix Halo"), 128 GB LPDDR5X, Radeon 8060S iGPU (gfx1151) | Running 30B–120B-parameter quantised/MoE models locally; several models resident at once; quiet 24/7 | Memory bandwidth (~250 GB/s) limits dense-model token speed; MoE models with few active parameters shine; ROCm/Vulkan stack is newer than CUDA |
| **GPU laptop / desktop** | RTX 4070 laptop (8 GB VRAM), 32 GB RAM | Image generation, small models, embeddings, dev | 8 GB VRAM forces small/quantised models and offloading |
| **Small VPS** | 2–4 vCPU, 4–8 GB RAM | Public-facing glue, relay, monitoring, DNS | Memory pressure when co-hosting many containers; keep databases off it |
| **NAS** | 2–4 bay Synology/TrueNAS | Snapshots, media, backup target | Not a compute node |
| **Hypervisor** | Any x86 box with ECC if possible, ZFS mirror | Proxmox host for general services and test VMs | Passthrough of GPUs needs IOMMU groups checked first |

## Sizing the AI node

- Rule of thumb for weights: `GB ≈ parameters(B) × bits/8` (Q4 ≈ 0.55–0.6 GB per billion parameters). Add KV cache:
  grows linearly with `context × parallel slots`.
- With **128 GB unified memory** you can keep e.g. one ~30B MoE model plus a large-context slot set resident and still
  have room for an image/video worker. Leave **≥ 15 GB free** for the OS and spikes; a watchdog that kills a job below that is cheap insurance.
- Prefer **MoE models** (small active parameter count) on bandwidth-limited hardware; prefer **dense models** where VRAM bandwidth is high.

## Storage layout (suggested)

```
/                      OS (can be reimaged)
/srv/models            GGUF / safetensors (large, re-downloadable; manifest tracks them)
/srv/apps              app data (backed up)
/srv/backups           local backup target + freeze snapshots
```

## Power and thermals

- Set a sane power profile (BIOS/`ryzenadj`/vendor tool); 24/7 inference at max boost is rarely worth the noise.
- Monitor GPU/CPU temperature and memory use with the same health check you use for services.
