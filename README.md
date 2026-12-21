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

SSH host configs need secrets from 1Password. When the script pauses:

1. sign in to 1Password
2. in 1Password `Settings → Developer` turn on:
   - "Use the SSH Agent"
   - "Integrate with 1Password CLI"
3. in macOS `System Settings → Privacy & Security → Files & Folders` turn on "Data shared by 1Password" for your terminal
4. press Enter

macOS may want to restart the terminal after step 3. In that case, or if you skipped the step (`s`), run it by hand:

```fish
ansible-playbook ansible/site.yml --limit (hostname -s) --tags post-install
```

#### Post-post-install

- log out and back in to apply the rest of the settings
- sign in to Tailscale, and add the CLI from `Settings → CLI Integration`
- allow "Accessibility" for the apps that ask for it
- on a MacBook, set the battery charge limit

### Minion

Minion has no 1Password, so these are done by hand, in this order. The secrets are in 1Password on the MacBook.

1. **OrbStack**: open it once, choose Docker, turn on "Start at login" and set the memory limit to 8 GB. Allow it to open when macOS says it was downloaded from the internet
2. **Drives**, only when they're new: `diskutil eraseDisk APFS <Name> GPT diskN`, then `sudo mdutil -i off /Volumes/<Name>`
   - `Immich` (WD 2 TB): Immich's photos
   - `Media` (WD 5 TB): Jellyfin's media
3. **Privacy & Security**:
   - `Files & Folders → OrbStack → Removable Volumes`. Without it Immich hangs at startup with no error
   - `Files & Folders → Jellyfin → Removable Volumes`, so Jellyfin can read `/Volumes/Media`
   - `Full Disk Access` for `/bin/bash` (all of it, not single folders), so the backup can read the drive. The first scheduled run also asks on Minion's screen
4. **SSH keys**, without a passphrase:
   ```fish
   ssh-keygen -t ed25519 -f ~/.ssh/github -N "" -C Minion   # public key to GitHub
   ssh-keygen -t ed25519 -f ~/.ssh/pie -N "" -C Pie
   ssh-keygen -t ed25519 -f ~/.ssh/hetzner -N "" -C Minion
   ```
   Then on the MacBook (`<storage box>` is the Storage Box address, `<user>@<user>.your-storagebox.de`):
   ```fish
   ssh minion 'cat ~/.ssh/pie.pub' | ssh pie 'cat >> ~/.ssh/authorized_keys'
   ssh minion 'cat ~/.ssh/hetzner.pub' | ssh pie 'sudo ssh -p 23 <storage box> install-ssh-key'
   ```
5. **Restic**: put the password from 1Password ("Restic – Hetzner Storage Box") in `~/.config/restic/password`, and `sftp://<storage box>:23/` in `~/.config/restic/repository`. Both with `chmod 600`
6. **`.env` files**: make `~/Stacks/immich/.env` and `~/Stacks/arcane/.env` from the `.env.example` next to them, with values from 1Password
7. **Arcane**: `cd ~/Stacks/arcane; and docker compose up -d`
   - first password: `docker cp arcane:/app/data/initial-admin-password - | tar -xO`, user `arcane`. Change it right away
   - `Settings → Images → Registries`: `ghcr.io`, user `noobieoffrailz`, a GitHub classic token with only `read:packages` (in 1Password)
8. **HTTPS for Arcane** (the iOS app needs it): `/Applications/Tailscale.app/Contents/MacOS/Tailscale serve --bg 3552`. Needs "HTTPS Certificates" on in Tailscale's DNS settings
9. **Immich**: `cd ~/Stacks/immich; and docker compose up -d`, or restore it from the backup
10. **Jellyfin** (`http://minion:8096`): open it once and allow it to open when macOS says it was downloaded from the internet. Then turn on starting at login, from Jellyfin's menu bar icon or `System Settings → General → Login Items`. The media is in `/Volumes/Media`
11. **Backup**: the playbook schedules it for 3:00. Run it once and check that the last exit code is 0:
    ```fish
    launchctl kickstart gui/(id -u)/local.minion.immich-backup
    launchctl print gui/(id -u)/local.minion.immich-backup | grep "last exit"
    ```
12. **Router** (`http://192.168.1.1 → Local Network → Static leases`): Minion → `192.168.1.233`. Take the MAC address from the router's Devices list, because `ifconfig` can show `02:00:00:00:00:00`

## Day to day

- **Local changes**: everything is symlinked, so changes are reflected instantly
- **Remote changes**: a git hook re-runs the playbook automatically after `git pull`
- **Packages**: edit `Brewfile` and run `bx`. It shows what's missing or extra on this machine and asks before installing or removing anything. Other machines ask the same after `git pull`

To run the playbook by hand (add `--ask-become-pass` if it needs sudo):

```fish
ansible-playbook ansible/site.yml --limit (hostname -s)
```

## Additions

**New machines**

Add these, all named after `hostname -s` (case-sensitive):

- an entry in `ansible/inventory.yml`
- `ansible/host_vars/<Name>.yml`
- `tools/fish/config/machines/<Name>.fish`

Both files set the same profile, which picks the `Brewfile` sections and the git identity (`tools/git/config/profiles/<profile>.profile`).

**New tools**

- make a `tools/<tool>/` folder with a `config/` folder, a `<tool>.fish`, or both
- the `.fish` file also has to be added to the list in `config.fish`

**Files for one machine**

- put them in `machines/<Name>/`, at the same path as in the home folder
- they're copied, not linked, so Docker containers can read them. Edit them in the repo: the next playbook run replaces a changed copy and keeps it next to it with a timestamp

**Launch agents**

- put the plist in `macos/LaunchAgents/` and add its name to `launch_agents`, either in `ansible/group_vars/macs.yml` (every machine) or in a machine's `host_vars`
- one that runs on a schedule goes to `scheduled_agents` instead. The playbook loads it but never starts it, so it doesn't run on every `git pull`

**SSH hosts**

- add `home/.ssh/config.d/<host>.tpl`, with secrets as 1Password references like `{{ op://Keys/<item-id>/<field> }}`
- run the post-install step

**macOS settings**

- add a line to `macos_defaults` in `ansible/group_vars/macs.yml`

**Themes and colors**

- for the shell, see `tools/fish/config/machines/<Name>.fish`
- additionally, see README files for the following tools:
  - `tools/eza/config/themes/catppuccin/`
  - `tools/lazygit/config/themes/catppuccin/`

## Gotchas

- `git pull` also resets macOS settings to what's in `macos_defaults`, and empties the Dock. Change settings in the repo, not only in System Settings
- Taking a launch agent off `launch_agents` doesn't remove it automatically!
  - unload with `launchctl bootout gui/(id -u)/<label>` and delete its link from `~/Library/LaunchAgents`
- Ghostty doesn't pick up config changes by itself, reload with `Cmd+Shift+,`
- The menu bar settings are undocumented numbers, so a macOS update might break them
- `com.tailscale.up` exists because the Tailscale app [doesn't reconnect after login - tailscale#21092](https://github.com/tailscale/tailscale/issues/21092). Remove when fixed.

## Credits

Props to [Catppuccin](https://catppuccin.com) for themes and colors 💜
