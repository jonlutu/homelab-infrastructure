# Networking patterns: pfSense, VLANs, DNS, Tailscale, Proxmox

## Segmentation (pfSense / OPNsense)

| VLAN | Purpose | Default firewall policy |
|---|---|---|
| 10 – Trusted | Personal devices | Out: allow; to servers: allow specific ports |
| 20 – Servers | Proxmox, AI node, NAS | In: only from Trusted + overlay on named ports; Out: allow updates |
| 30 – IoT | Cameras, TVs, printers | No access to other VLANs; internet only |
| 40 – Guest | Visitors | Internet only, client isolation |

Rules of thumb:

- **Default deny** per interface; add the narrowest allow rule and give it a description.
- Put the ISP device in **bridge/IP-passthrough mode** if it supports it, to avoid double NAT; otherwise place the firewall in the router's DMZ and keep the ISP admin interface reachable only from a management address.
- Use **DNS Resolver (Unbound) host overrides** for internal names (`ai.home.arpa`) so apps use names, not addresses. `home.arpa` is the reserved suffix for home networks (RFC 8375).
- Reserve **DHCP static mappings** for servers; keep them outside the dynamic pool.
- Back up the firewall config (XML) after every change and keep the last N copies off the box.

## Overlay network (Tailscale)

- Each machine joins the tailnet; use **tags** (`tag:server`, `tag:ai`) and ACLs so personal devices can reach servers but servers cannot reach each other unless needed.
- Publish a loopback service to the tailnet instead of binding it publicly:

  ```bash
  tailscale serve --bg --https=8443 http://127.0.0.1:8097
  tailscale serve status
  ```

- Use **MagicDNS** names in docs as `<machine>.<tailnet>.ts.net` placeholders; never commit your real tailnet name.
- **Subnet router** (on pfSense or a Proxmox LXC) exposes the LAN to the tailnet when you need to reach devices that can't run the client. Approve routes in the admin console.
- **Exit node** only on a machine you trust and monitor.
- Enable **key expiry** on laptops/phones; disable it only for servers, and restrict those with ACLs.

## Proxmox networking

- One Linux bridge per VLAN-aware uplink: `vmbr0` with `bridge-vlan-aware yes`, then set the VLAN tag on each VM/LXC NIC.
- Keep the **management interface on its own VLAN**, not reachable from Guest/IoT.
- Cluster/backup traffic can use a separate NIC if you have one; otherwise rate-limit backup jobs.
- GPU/PCIe passthrough: check IOMMU groups (`find /sys/kernel/iommu_groups -type l`), blacklist the host driver, bind `vfio-pci`, and test a VM before relying on it.
- LXC for lightweight services (unprivileged where possible); VMs for anything needing its own kernel or devices.

## Verifying changes

```bash
ip -br a ; ip route                # addresses, default route
resolvectl status                  # DNS servers per link
dig +short ai.home.arpa @<firewall-lan-ip>
tailscale status ; tailscale ping <peer>
curl -sS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/v1/models
```

Test from a client on each VLAN after rule changes; a rule that "should" work is not verified until a packet passes.
