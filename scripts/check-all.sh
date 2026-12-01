#!/usr/bin/env bash
# READ-ONLY health check. Prints PASS / WARN / FAIL lines and a SUMMARY. Exit code 1 if any FAIL.
# Config: ${HOMELAB_CHECK_CONF:-~/.config/homelab/check.conf} (see configs/check.conf.example).
set -uo pipefail

CONF="${HOMELAB_CHECK_CONF:-$HOME/.config/homelab/check.conf}"
USER_SERVICES=(); HTTP_CHECKS=(); DISKS=("/|85|93"); MIN_FREE_MEM_GB=15
BACKUP_STATUS_FILE=""; BACKUP_MAX_AGE_HOURS=30; SECRET_FILES=(); MODELS_MANIFEST=""
# shellcheck disable=SC1090
[ -f "$CONF" ] && . "$CONF" || echo "INFO  no config at $CONF, using defaults"

PASS=0; WARN=0; FAIL=0
pass(){ echo "PASS  $*"; PASS=$((PASS+1)); }
warn(){ echo "WARN  $*"; WARN=$((WARN+1)); }
fail(){ echo "FAIL  $*"; FAIL=$((FAIL+1)); }

# systemd user services
for s in "${USER_SERVICES[@]}"; do
  if systemctl --user is-active --quiet "$s"; then pass "service $s active"; else fail "service $s not active"; fi
done

# HTTP endpoints
for c in "${HTTP_CHECKS[@]}"; do
  IFS='|' read -r name url want <<<"$c"
  got=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$url" || true)
  if [ "$got" = "$want" ]; then pass "http $name ($got)"; else fail "http $name expected $want got ${got:-none}"; fi
done

# disks
for d in "${DISKS[@]}"; do
  IFS='|' read -r path w f <<<"$d"
  [ -d "$path" ] || { warn "disk $path missing"; continue; }
  used=$(df -P "$path" | awk 'NR==2{gsub("%","",$5); print $5}')
  if [ "$used" -ge "$f" ]; then fail "disk $path ${used}% used"
  elif [ "$used" -ge "$w" ]; then warn "disk $path ${used}% used"
  else pass "disk $path ${used}% used"; fi
done

# memory
avail_kb=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
avail_gb=$((avail_kb/1024/1024))
if [ "$avail_gb" -lt "$MIN_FREE_MEM_GB" ]; then warn "memory available ${avail_gb} GB < ${MIN_FREE_MEM_GB} GB"; else pass "memory available ${avail_gb} GB"; fi

# backup freshness
if [ -n "$BACKUP_STATUS_FILE" ]; then
  if [ -r "$BACKUP_STATUS_FILE" ]; then
    read -r ts state _ < "$BACKUP_STATUS_FILE"
    age_h=$(( ( $(date +%s) - ${ts:-0} ) / 3600 ))
    if [ "$state" != "OK" ]; then fail "backup last run state=$state"
    elif [ "$age_h" -gt "$BACKUP_MAX_AGE_HOURS" ]; then warn "backup is ${age_h}h old"
    else pass "backup OK ${age_h}h ago"; fi
  else warn "backup status file not found"; fi
fi

# secret file permissions (contents are never read)
for f in "${SECRET_FILES[@]}"; do
  if [ ! -e "$f" ]; then warn "secret file missing: $f"; continue; fi
  mode=$(stat -c %a "$f")
  if [ "$mode" = "600" ] || [ "$mode" = "400" ]; then pass "secret mode $mode: $f"; else fail "secret mode $mode (want 600): $f"; fi
done

# model manifest sizes
if [ -n "$MODELS_MANIFEST" ]; then
  if python3 -I "$(dirname "$0")/models-manifest.py" check "$MODELS_MANIFEST" >/dev/null 2>&1; then pass "model files match manifest"
  else warn "model files differ from manifest (run models-manifest.py check)"; fi
fi

echo "SUMMARY pass=$PASS warn=$WARN fail=$FAIL"
[ "$FAIL" -eq 0 ]
