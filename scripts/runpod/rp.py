#!/usr/bin/env python3
"""Tiny Runpod helper (stdlib only). Reads RUNPOD_API_KEY / RUNPOD_ENDPOINT_ID from the environment.

  rp.py me                 # account balance and spend rate (GraphQL)
  rp.py health             # serverless endpoint health (jobs/workers)
  rp.py status JOB_ID      # job status
  rp.py pods               # list pods (so you can confirm none are left running)
"""
import json, os, sys, urllib.request

UA = "homelab-runpod-helper/1.0"  # some CDN rules reject the default Python User-Agent


def call(url, data=None):
    key = os.environ.get("RUNPOD_API_KEY") or sys.exit("set RUNPOD_API_KEY")
    headers = {"Authorization": f"Bearer {key}", "User-Agent": UA, "Content-Type": "application/json"}
    req = urllib.request.Request(url, data=json.dumps(data).encode() if data else None, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def endpoint():
    return os.environ.get("RUNPOD_ENDPOINT_ID") or sys.exit("set RUNPOD_ENDPOINT_ID")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "me":
        q = {"query": "query { myself { clientBalance currentSpendPerHr } }"}
        print(json.dumps(call("https://api.runpod.io/graphql", q), indent=1))
    elif cmd == "health":
        print(json.dumps(call(f"https://api.runpod.ai/v2/{endpoint()}/health"), indent=1))
    elif cmd == "status" and len(sys.argv) > 2:
        print(json.dumps(call(f"https://api.runpod.ai/v2/{endpoint()}/status/{sys.argv[2]}"), indent=1))
    elif cmd == "pods":
        for p in call("https://rest.runpod.io/v1/pods"):
            print(p.get("id"), p.get("name"), p.get("desiredStatus"))
    else:
        print(__doc__); sys.exit(2)
