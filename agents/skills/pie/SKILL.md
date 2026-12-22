---
name: pie
description: "Work on Pie, the Raspberry Pi: Pi-hole, DNS, Caddy, HTTPS and ile.me addresses, Tailscale subnet router, NUT and the UPS. Use when a name doesn't open, DNS or the VPN fails, or one of these needs a change."
---

Read `AGENTS.md`, `docs/pie.md` and `docs/network.md` in `~/Development/covenant`.

Check first, on Minion:

```sh
ssh pie "sh -c 'uptime; docker ps --format \"{{.Names}}: {{.Status}}\"; systemctl --failed --no-pager; upsc cyberpower ups.status'"
dig +short immich.ile.me @192.168.1.240
curl -sI https://immich.ile.me | head -1
```

The whole home uses Pie for DNS. Ask Iivo before restarting Pie, Pi-hole or Docker there.
