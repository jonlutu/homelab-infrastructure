#!/usr/bin/env python3
"""Build or check a manifest of model files. sha256 comes from the Hugging Face API (lfs.oid); nothing is hashed locally.

usage:
  models-manifest.py build [SOURCES.json] [OUT.json]   # ask Hugging Face, write manifest
  models-manifest.py check [MANIFEST.json]             # compare local file sizes with the manifest (read-only)

SOURCES.json is a list of {"where": str, "path": local path, "repo": "org/name", "file": "path/in/repo"}.
Set HF_TOKEN for gated repos (read from the environment, never printed).
"""
import json, os, sys, urllib.parse, urllib.request

HERE = os.path.dirname(os.path.realpath(__file__))
DEFAULT_SOURCES = os.path.join(HERE, "..", "manifests", "models.sources.example.json")
DEFAULT_OUT = os.path.join(HERE, "..", "manifests", "models.json")
UA = "homelab-models-manifest/1.0"


def hf_info(repo: str, file: str) -> dict:
    url = f"https://huggingface.co/api/models/{repo}/paths-info/main"
    data = json.dumps({"paths": [file], "expand": False}).encode()
    headers = {"User-Agent": UA, "Content-Type": "application/json"}
    if os.environ.get("HF_TOKEN"):
        headers["Authorization"] = "Bearer " + os.environ["HF_TOKEN"]
    req = urllib.request.Request(url, data=data, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as r:
        items = json.load(r)
    if not items:
        raise SystemExit(f"not found: {repo}/{file}")
    it = items[0]
    return {"size": it["size"], "sha256": (it.get("lfs") or {}).get("oid", "")}


def build(src_path: str, out_path: str) -> None:
    with open(src_path) as f:
        sources = json.load(f)
    out = []
    for s in sources:
        info = hf_info(s["repo"], s["file"])
        out.append({**s, **info})
        print(f"ok  {s['repo']}/{s['file']}  {info['size']} bytes")
    with open(out_path, "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print(f"wrote {out_path} ({len(out)} files)")


def check(manifest_path: str) -> int:
    with open(manifest_path) as f:
        items = json.load(f)
    bad = 0
    for it in items:
        p = os.path.expanduser(it["path"])
        if not os.path.exists(p):
            print(f"MISSING {p}"); bad += 1
        elif os.path.getsize(p) != it["size"]:
            print(f"SIZE    {p} have {os.path.getsize(p)} want {it['size']}"); bad += 1
    print(f"{len(items) - bad}/{len(items)} files match")
    return 1 if bad else 0


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "build":
        build(sys.argv[2] if len(sys.argv) > 2 else DEFAULT_SOURCES,
              sys.argv[3] if len(sys.argv) > 3 else DEFAULT_OUT)
    elif cmd == "check":
        sys.exit(check(sys.argv[2] if len(sys.argv) > 2 else DEFAULT_OUT))
    else:
        print(__doc__); sys.exit(2)
