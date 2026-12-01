# Secrets handling

## Principles

1. **Never in git, logs, chat or screenshots.** The repository contains names and paths only.
2. One file per secret (or per service env file), **mode 600**, in `~/.config/homelab/` (or a secrets manager).
3. Read secrets **inline** in a command instead of printing them:

   ```bash
   curl -s https://api.example.com/v1/me -H "Authorization: Bearer $(cat ~/.config/homelab/example.key)"
   ```

4. Use **least-privilege** keys; give each service its own.
5. **Rotate** on suspicion and on a schedule; a leaked key in git history is burned even after deletion.
6. Scan before publishing: `gitleaks detect` and `trufflehog git file://. --only-verified`.

## Inventory template (names only)

| Secret | Used by | Stored at | Rotate |
|---|---|---|---|
| `RUNPOD_API_KEY` | scripts/runpod | `~/.config/homelab/runpod.key` | yearly |
| `RUNPOD_S3_*` | scripts/runpod/s3*.py | `~/.config/homelab/runpod-s3.env` | yearly |
| `HF_TOKEN` | model downloads | `~/.config/homelab/hf.token` | yearly |
| `<app>_API_KEY` | app | `~/.config/homelab/<app>.env` | on change of staff/device |

## Pre-commit habit

```bash
git diff --cached | grep -nEi '(api[_-]?key|secret|token|passw)' && echo "review the lines above"
```
