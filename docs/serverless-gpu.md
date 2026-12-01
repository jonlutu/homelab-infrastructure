# Burst GPU: serverless endpoint + network volume

For jobs the local box is too slow for (large video/image models), a serverless GPU endpoint scales to zero and bills per second of work.

## Pieces

| Piece | Purpose |
|---|---|
| **Container image** | Small image: ComfyUI (pinned commit) + handler + custom nodes. **No model weights** in the image |
| **Network volume** | Holds model files (tens to hundreds of GB), mounted at `/runpod-volume`; created once in a datacenter that has the GPU type you want |
| **Endpoint** | Serverless config: GPU type(s), `workersMin=0`, `workersMax=1..N`, idle timeout, execution timeout, attached volume |
| **Client** | Submits `/run`, polls `/status/<job>`, downloads the result |

## Cost safety checklist

- `workersMin = 0`; set `workersMax` to the smallest useful number.
- Execution timeout set (e.g. 30 min) so a stuck job can't bill forever.
- A **confirmation step** in the client for anything that costs money, plus a daily/monthly cap in the calling app.
- Temporary "fill the volume" pods are **deleted** as soon as downloads finish; list pods after every session.
- Keep endpoint settings in a file (`scripts/runpod/endpoint-settings.example.json`) so they can be recreated.

## Filling the volume

Options: (a) a short-lived pod with the volume attached running a download script, (b) the volume's **S3-compatible API** to upload from a local machine (`scripts/runpod/s3up.py`, `s3ls.py`). Verify sizes against the model manifest (`scripts/models-manifest.py check`).

## Environment variables used by the helpers

| Variable | Meaning |
|---|---|
| `RUNPOD_API_KEY` | API key for REST/GraphQL (never commit) |
| `RUNPOD_ENDPOINT_ID` | Serverless endpoint id |
| `RUNPOD_VOLUME_ID` | Network volume id (also the S3 bucket name) |
| `RUNPOD_DC` | Datacenter id, e.g. `US-XX-1` (selects the S3 host `s3api-<dc>.runpod.io`, lowercase) |
| `RUNPOD_S3_ACCESS_KEY`, `RUNPOD_S3_SECRET_KEY` | S3 API credentials created in the console |

Notes: some REST endpoints sit behind a CDN that rejects the default Python User-Agent (HTTP 403 / Cloudflare error 1010); the helpers send an explicit one, and `curl` always works.
Check the provider's current documentation for API paths and limits before relying on them.
