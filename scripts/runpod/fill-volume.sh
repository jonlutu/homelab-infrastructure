#!/usr/bin/env bash
# Run INSIDE a short-lived pod with the network volume mounted at /runpod-volume.
# Downloads the files listed in a text file ("<repo> <path-in-repo> <dest-under-volume>") from Hugging Face.
# Needs HF_TOKEN only for gated repos. DELETE THE POD when this finishes (it bills by the minute).
set -euo pipefail
LIST="${1:?usage: fill-volume.sh LIST.txt}"
V=/runpod-volume
get(){ local repo=$1 file=$2 dest=$3
  mkdir -p "$V/$(dirname "$dest")"
  [ -s "$V/$dest" ] && { echo "have $dest"; return; }
  curl -fL --retry 3 -H "Authorization: Bearer ${HF_TOKEN:-}" -o "$V/$dest.part" \
    "https://huggingface.co/$repo/resolve/main/$file" && mv "$V/$dest.part" "$V/$dest"
  echo "got  $dest"; }
while read -r repo file dest; do
  [ -z "${repo:-}" ] || [[ $repo == \#* ]] || get "$repo" "$file" "$dest" &
done < "$LIST"
wait
du -sh "$V"
