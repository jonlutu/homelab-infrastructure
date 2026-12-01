# Containers and services: Podman, quadlet, systemd user units

## Why rootless + user units

- A compromised container is an unprivileged user, not root.
- Services start at boot **without a login** once lingering is enabled: `sudo loginctl enable-linger "$USER"`.
- One mental model: `systemctl --user` + `journalctl --user`.

## Native services (llama-swap, ComfyUI, custom apps)

See [`configs/systemd/`](../configs/systemd). Install:

```bash
mkdir -p ~/.config/systemd/user
cp configs/systemd/llm-gateway.service.example ~/.config/systemd/user/llm-gateway.service
systemctl --user daemon-reload
systemctl --user enable --now llm-gateway.service
journalctl --user -u llm-gateway -n 80 --no-pager
```

Conventions:

- `Restart=on-failure`, `RestartSec=5`.
- `Environment=` for non-secret config; `EnvironmentFile=%h/.config/homelab/<svc>.env` (mode 600) for secrets.
- Bind to `127.0.0.1`.
- `MemoryMax=` on anything that can run away (media workers).

## Containers with quadlet

A quadlet file describes a container; systemd generates the unit. See [`configs/quadlet/`](../configs/quadlet).

```bash
mkdir -p ~/.config/containers/systemd
cp configs/quadlet/chat-ui.container.example ~/.config/containers/systemd/chat-ui.container
systemctl --user daemon-reload
systemctl --user start chat-ui.service     # unit name = file name
podman logs --tail 80 chat-ui
```

Conventions:

- **Pin images by digest** (`Image=docker.io/org/app@sha256:...`) once a version is known-good; record it in `manifests/versions.json`.
- `PublishPort=127.0.0.1:3000:8080` (loopback only).
- Volumes get `:Z` on SELinux hosts; keep data under a single `/srv/apps/<name>` tree.
- `AutoUpdate=registry` only for non-critical containers; for the rest, update deliberately.

## Updating safely

1. Run the health check; note baseline.
2. Back up the data dir (`cp -a` or a freeze snapshot).
3. Change one thing (image digest, release tag).
4. Re-run the component test and the health check; the FAIL count must not rise.
5. Roll back by restoring the previous pin; keep the old image until the new one has run for a day.
