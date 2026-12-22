# Covenant
> A formal, solemn, and binding agreement between multiple computers  

<img width="1456" height="816" alt="511664216-88a435cb-2ddf-4709-bb99-d6a41871a2a9" src="https://github.com/user-attachments/assets/82264ecb-fe08-4f15-b0b1-1599b2d5a020" />

## Installation

> [!TIP]
> If something fails halfway, just run it again

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/noobieoffrailz/covenant/main/bootstrap.sh)" -- <Name>
```

The script will:
- install `Homebrew`
- clone this repo
- rename the machine to `<Name>` (it asks if you leave that out)
- run `brew bundle` and then the playbook
- pause for 1Password, then run the post-install step (skipped if 1Password isn't installed)

### Post-install

> [!NOTE]
> **Post-install** never runs on its own, not even after `git pull`. This is so that 1Password won't keep asking for Touch ID.

Some things need secrets from 1Password, like the SSH host configs. Near the end, the installation process stops and asks you to:

1. sign in to 1Password
2. in 1Password `Settings → Developer` turn on:
   - "Use the SSH Agent"
   - "Integrate with 1Password CLI"
3. in macOS `System Settings → Privacy & Security → Files & Folders` turn on "Data shared by 1Password" for the terminal
4. return to the terminal and press Enter

If you skip it (`s`), or macOS restarts the terminal, run it later:

```fish
ansible-playbook ansible/site.yml --limit (hostname -s) --tags post-install
```

#### Post-post-install

- **Log out and back in**: this will apply rest of the changes
- **Tailscale**: sign in, and enable "CLI Integration"
  - Settings → CLI Integration → "Add Now"
- **System Settings**:
  - allow "Accessibility" for installed apps
  - update "Battery" charge limit
- **Minion**: continue with [docs/minion.md](docs/minion.md)

## Day to day

- **Local changes**: everything is symlinked, so changes are reflected instantly
- **Remote changes**: a git hook re-runs the playbook automatically after `git pull`
- **Packages**: edit `Brewfile`, followed by `bx`. It asks before installing or removing anything
- **Status**: `cs` shows what needs attention on this machine. On Minion it also shows Pie

To run the playbook by hand (add `--ask-become-pass` if it needs sudo):

```fish
ansible-playbook ansible/site.yml --limit (hostname -s)
```

## Docs

- [docs/changing.md](docs/changing.md): adding machines, tools and settings, and gotchas
- [docs/minion.md](docs/minion.md): Mac mini, runs Immich, Jellyfin and backups
- [docs/pie.md](docs/pie.md): Raspberry Pi, runs Pi-hole, Caddy, Tailscale and the UPS
- [docs/network.md](docs/network.md): `ile.me` addresses and DNS
- [docs/backup.md](docs/backup.md): checking and restoring backups
- [docs/media.md](docs/media.md): naming movies and shows for Jellyfin
- [AGENTS.md](AGENTS.md): instructions for AI agents

## Credits

Props to [Catppuccin](https://catppuccin.com) for themes and colors 💜
