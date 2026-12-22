---
name: minion
description: "Work on Minion, the always-on Mac mini: Immich, Jellyfin, Arcane, OrbStack, varlock, launchd, external drives, macOS permissions. Use when one of these has a problem or needs a change."
---

Read `AGENTS.md` and `docs/minion.md` in `~/Development/covenant`.

Check first, on Minion (from Compooter: `ssh minion`):

```sh
docker ps --format '{{.Names}}: {{.Status}}'
curl -s http://localhost:2283/api/server/ping
curl -s http://localhost:8096/health
df -h / /Volumes/Immich /Volumes/Media
```

If a command hangs, macOS is probably asking for a permission on Minion's screen. Ask Iivo to check with Screen Sharing.
