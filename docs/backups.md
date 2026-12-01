# Backups

## Layers (3-2-1)

| Layer | Tool | Frequency | Restores |
|---|---|---|---|
| Hypervisor guests | Proxmox Backup Server (or `vzdump`) | nightly | Whole VM/LXC |
| App data | `restic` / `borg` / `rsync --link-dest` from `/srv/apps` | nightly | Files and databases (dump DBs first) |
| Config + repos | `scripts/freeze.sh` (git bundles + configs + SHA256SUMS) | before risky changes, weekly | Rebuild from scratch |
| Offsite | Second copy on NAS at another location or object storage (encrypted) | weekly | Disaster recovery |

## Rules

- **Models are not backed up** (re-downloadable); the *manifest* is.
- Databases: use the engine's dump (`pg_dump`, `sqlite3 .backup`), not a copy of live files.
- Backup jobs write a status file (`~/.local/state/backup.status`: timestamp + OK/FAIL) that `check-all.sh` reads; a stale file is a WARN.
- **Test restores** quarterly: restore into a scratch dir/VM and run the component test.
- Encrypt anything leaving the house; keep the key separately from the data.

## Example nightly unit

`configs/systemd/backup.service.example` + `backup.timer.example` run a script, then write the status file.
