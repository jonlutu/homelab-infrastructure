#!/usr/bin/env bash
# Publish loopback services to the tailnet (HTTPS, tailnet members only).
set -euo pipefail
tailscale serve --bg --https=443  http://127.0.0.1:3000   # chat UI
tailscale serve --bg --https=8443 http://127.0.0.1:8080   # LLM gateway
tailscale serve status
