#!/usr/bin/env bash
# Freeze snapshot: read-only on every source; writes ONLY to $FREEZE_DIR/freeze-<timestamp>/
# Contains: git bundles (+ uncommitted diff + status) for each repo, selected config files (secrets excluded),
# a pins manifest, SHA256SUMS and a README. PASS when the last line says "FREEZE OK".
#
#   FREEZE_REPOS="$HOME/src/app1 $HOME/src/app2" \
#   FREEZE_FILES="$HOME/.config/llama-swap/config.yaml $HOME/.config/systemd/user" \
#   FREEZE_DIR=/srv/backups bash scripts/freeze.sh
set -euo pipefail
umask 077
FREEZE_DIR="${FREEZE_DIR:-/srv/backups}"
FREEZE_REPOS="${FREEZE_REPOS:-}"
FREEZE_FILES="${FREEZE_FILES:-}"
command -v git >/dev/null || { echo "FAIL git is required"; exit 1; }
[ -z "$FREEZE_FILES" ] || command -v rsync >/dev/null || { echo "FAIL rsync is required for FREEZE_FILES"; exit 1; }
OUT="$FREEZE_DIR/freeze-$(date +%Y%m%d-%H%M)"
[ -e "$OUT" ] && { echo "FAIL $OUT already exists, wait a minute"; exit 1; }
mkdir -p "$OUT"/{bundles,diffs,configs,manifests}
log(){ echo "$(date +%T) $*" | tee -a "$OUT/freeze.log"; }

# never copy these, wherever they appear
NOSECRET=(--exclude='*.key' --exclude='*.token' --exclude='*.env' --exclude='*.env.*' --exclude='*secret*'
          --exclude='*.pem' --exclude='id_*' --exclude='*_ed25519*' --exclude=known_hosts)

for dir in $FREEZE_REPOS; do
  [ -d "$dir/.git" ] || { log "skip $dir (not a git repo)"; continue; }
  name=$(basename "$dir")
  git -C "$dir" bundle create "$OUT/bundles/$name.bundle" --all 2>>"$OUT/freeze.log"
  git -C "$dir" bundle verify "$OUT/bundles/$name.bundle" >>"$OUT/freeze.log" 2>&1
  git -C "$dir" diff HEAD > "$OUT/diffs/$name.diff" || true
  git -C "$dir" status --porcelain > "$OUT/diffs/$name.status"
  echo "$name $(git -C "$dir" rev-parse HEAD)" >> "$OUT/manifests/git-heads.txt"
  log "bundle $name $(git -C "$dir" log -1 --format=%h)"
done

for f in $FREEZE_FILES; do
  [ -e "$f" ] || { log "skip $f (missing)"; continue; }
  rsync -a "${NOSECRET[@]}" "$f" "$OUT/configs/"
  log "config $f"
done

if command -v podman >/dev/null 2>&1; then
  podman ps --format '{{.Names}} {{.ImageID}} {{.Image}}' > "$OUT/manifests/containers.txt" 2>/dev/null || true
fi

cat > "$OUT/README.txt" <<EOT
Freeze snapshot $(date -Is) on $(hostname -s)
bundles/   git bundles: git clone bundles/<name>.bundle <dir>
diffs/     uncommitted changes and status at freeze time
configs/   selected config files (secret-looking files excluded)
manifests/ git HEADs and running container images
EOT

( cd "$OUT" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS )
( cd "$OUT" && sha256sum -c --quiet SHA256SUMS ) && log "checksums verified"
echo "FREEZE OK $OUT"
