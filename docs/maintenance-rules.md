# Maintenance rules (humans and automation agents)

1. **Health check first.** `bash scripts/check-all.sh`; read every `FAIL`/`WARN`. Fix only what the task is about.
2. **Back up before editing**: `cp -a FILE FILE.bak-$(date +%Y%m%d-%H%M)`; mention the backup path in your notes.
3. **One change at a time**, test, then the next.
4. **Test the outcome, not the command**: the page loads, the model answers, the job finishes.
5. **Delete only what you created** in the task, inside `/tmp` or a named scratch folder. No recursive deletes on model, data, backup or home directories.
6. **Never print secrets**; read them inline; never put them in git/logs/chat.
7. **Ask a human before**: spending money, deleting data, restarting a service others use, changing shared config, anything irreversible.
8. **Don't evict a busy model.** Check the gateway's `/running` before touching its config.
9. **Stop when stuck**: two failed attempts → restore the backup and report symptoms.
10. **Write it down**: update the manifest (`manifests/versions.json`) when a pin changes, then run `scripts/freeze.sh`.

## Reading logs

| Component | Command |
|---|---|
| Native user service | `journalctl --user -u <name> -n 80 --no-pager` |
| Container | `podman logs --tail 80 <name>` |
| Gateway state | `curl -s http://127.0.0.1:8080/running` |
| Backup | `cat ~/.local/state/backup.status` |

Search for: `Traceback`, `Error`, `FAIL`, `refused`, `killed`, `out of memory`.

## Known-problem table (template)

| Symptom | Cause | Fix |
|---|---|---|
| Model fails to load after upgrade | llama.cpp build changed flags | Re-read `--help`, restore previous pinned build |
| Garbage/black images on a new GPU stack | Precision/offload defaults | Try the framework's bf16 / disable-offload flags, one at a time |
| Job killed with "out of memory" | Free memory below watchdog threshold | Unload other models, reduce context/parallel slots |
| Python calls to a provider API get HTTP 403 (CDN) | Default User-Agent blocked | Send an explicit User-Agent or use `curl` |
| `curl` to a service hangs | Bound to loopback on another host | Use `tailscale serve` or SSH tunnel |

Add rows as you learn; keep each to symptom → cause → exact fix.
