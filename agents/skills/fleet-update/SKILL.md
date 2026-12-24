---
name: fleet-update
description: "Check for and install updates on Minion and Pie: Homebrew, apt, container images, Immich, Caddy. Use when Iivo asks if a machine is up to date or wants updates installed."
---

Read `AGENTS.md` in `~/Development/covenant` first. Run these on Minion.

## Check

```sh
brew update --quiet; brew outdated --greedy
softwareupdate --list
ssh pie "sh -c 'sudo apt-get update -qq; apt list --upgradable 2>/dev/null; test -e /var/run/reboot-required && echo restart needed'"
```

Give Iivo a short list of what would change, major versions separately. Install only what he says ok to.

## Install

- **Homebrew**: `brew upgrade <names>`
  - ask before updating OrbStack, it stops the containers
  - after updating Jellyfin, ask Iivo to put the Spotlight banner back, see "Jellyfin update" in `docs/minion.md`
- **Pie**: `ssh pie "sh -c 'sudo apt-get -y full-upgrade'"`
  - if it asks about `sshd_config`, keep the installed version
- **Immich**: see `docs/minion.md`
- **Caddy**: see `docs/pie.md`
- **Arcane** on Minion: in `~/Stacks/arcane`, `varlock run -- docker compose pull` and `varlock run -- docker compose up -d`
- **Pi-hole and the Arcane agent** on Pie: in `~/Stacks/<name>`, `sudo docker compose pull; sudo docker compose up -d`
  - updating Pi-hole breaks DNS for a moment
- **macOS**: Iivo does this himself, it restarts Minion

Check that the services work, see the skills `minion` and `pie`.
