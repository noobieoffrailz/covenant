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

Minion doesn't have the 1Password app, so these are done by hand. The secrets are in 1Password on the MacBook.

#### Basics

1. **Automatic login** as `minion`: `System Settings → Users & Groups → Automatically log in as`
   - check: `defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser` → `minion`
2. **FileVault off**, needed for automatic login: `System Settings → Privacy & Security → FileVault`
   - check: `fdesetup status` → `FileVault is Off.`
3. **Remote Login**: `System Settings → General → Sharing → Remote Login`
   - check: `sudo systemsetup -getremotelogin` → `Remote Login: On`
4. **Screen Sharing**: `System Settings → General → Sharing → Screen Sharing`
   - check: `sudo launchctl print system/com.apple.screensharing | grep -m1 state` → `running`
5. **Router** (`http://192.168.1.1 → Local Network → Static leases`): Minion → `192.168.1.233`. Take the MAC address from the router's Devices list, because `ifconfig` can show `02:00:00:00:00:00`
6. **UPS**: the playbook installs the NUT client, but not its password. Replace `{{ UPSMON_PASSWORD }}` in `/opt/homebrew/etc/nut/upsmon.conf` (`sudo vim`) with the password of the `minion` user in Pie's `/etc/nut/upsd.users` (or 1Password), then:
   ```fish
   sudo launchctl kickstart -k system/org.networkupstools.upsmon
   ```
   - check: `ps aux | grep [u]psmon` → two processes, `root` and `nobody`
   - don't use `brew services start nut`, it starts a second, useless `upsmon`
7. **Power test**, not done yet: shut Minion down, unplug it for 10 s and plug it back in. If it doesn't start by itself, set `autorestart: 1` in `ansible/host_vars/Minion.yml` and run the playbook with `--ask-become-pass`

#### Docker, Immich and backups

1. **OrbStack**: open it once, choose Docker, turn on "Start at login" and set the memory limit to 8 GB. Allow it to open when macOS says it was downloaded from the internet
2. **Immich drive** (WD 2 TB), only when it's new: `diskutil eraseDisk APFS Immich GPT diskN`, then `sudo mdutil -i off /Volumes/Immich`
3. **Privacy & Security**:
   - `Files & Folders → OrbStack → Removable Volumes`. Without it Immich hangs at startup with no error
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
5. **1Password token**: Minion reads its secrets from the `Fleet` vault with a service account. Put its token in `~/.config/op/fleet-token` (`chmod 600`)
   - items, value in the `password` field, don't rename them: `Immich: Database`, `Arcane: Encryption key`, `Hetzner: Restic` (its URL is the Storage Box: `sftp://<storage box>:23/`)
   - check: `~/Development/covenant/ansible/fleet.sh "Hetzner: Restic" > /dev/null; and echo ok`
6. **Stacks** are always started with [varlock](https://varlock.dev), which reads `.env.schema` and gets the secrets from 1Password. There are no `.env` files. Restarting works in Arcane, but redeploying or updating a stack doesn't: it stops with `start with varlock`
7. **Arcane**: `cd ~/Stacks/arcane; and varlock run -- docker compose up -d`
   - first password: `docker cp arcane:/app/data/initial-admin-password - | tar -xO`, user `arcane`. Change it right away
   - `Images → Registries → Add Registry`: type "Generic (Docker / OCI)", URL `ghcr.io`, user `noobieoffrailz`, and as the token a GitHub **classic** personal access token with only `read:packages` and no expiry. Fine-grained tokens don't work with ghcr.io. The token is in Arcane's 1Password item. Without it Arcane's image update check hits ghcr.io's limit (`toomanyrequests`)
8. **Immich**: `cd ~/Stacks/immich; and varlock run -- docker compose up -d`, or restore it from the backup
9. **Backup**: the playbook schedules it for 3:00. Run it once and check that the last exit code is 0:
    ```fish
    launchctl kickstart gui/(id -u)/local.minion.immich-backup
    launchctl print gui/(id -u)/local.minion.immich-backup | grep "last exit"
    ```

#### Jellyfin

1. **Media drive** (WD 5 TB), only when it's new: `diskutil eraseDisk APFS Media GPT diskN`, then `sudo mdutil -i off /Volumes/Media`
2. **First launch**: open Jellyfin once and allow it to open when macOS says it was downloaded from the internet
3. **Start at login**: `System Settings → General → Login Items → Open at Login → Jellyfin`
4. **Drive permission**: on the first library scan, allow access to the external drive on Minion's screen (Removable Volumes). Without it the libraries stay empty
5. **Setup wizard** at `http://minion:8096`:
   - admin user from 1Password
   - libraries: **Movies** (`/Volumes/Media/Movies` and `/Volumes/Media/Documentaries`) and **Shows** (`/Volumes/Media/Series`)
   - metadata: English, Finland
   - "Allow remote connections" on, automatic port mapping off
6. **Hardware transcoding**: `Dashboard → Playback → Transcoding`: Apple VideoToolbox, every hardware decoding codec on, hardware encoding on, "Allow encoding in HEVC format" on
7. **`mov.ile.me`** on Pie: a Pi-hole Local DNS record `mov.ile.me` → `192.168.1.240`, and a `handle` block in the `*.ile.me` section of the Caddyfile with `reverse_proxy 192.168.1.233:8096`
8. **Apple TV**: Infuse → Add Media Server → Jellyfin, address `192.168.1.233`, port `8096`. The IP, not `mov.ile.me`, so watching doesn't depend on Pie
9. **Naming**, no brackets in folder names:
   - movies: `Movies/Name (Year)/Name (Year).ext`, subtitles `Name (Year).en.srt`
   - shows: `Series/Show (Year)/Season NN/Show SxxEyy.ext`, specials in `Specials/`

### Pie

Raspberry Pi 4 with Raspberry Pi OS Lite. Runs DNS (Pi-hole), HTTPS for `*.ile.me` (Caddy), the Tailscale subnet router and the UPS server (NUT). The playbook runs on Minion and works over SSH. The repo itself isn't on Pie, only copies of the files it needs:

```fish
ansible-playbook ansible/site.yml --limit Pie
```

- **Settings** are in `machines/Pie/` and `ansible/host_vars/Pie.yml`. Pi-hole's DNS names are in its `compose.yaml` and can't be changed in the web interface
- **Secrets** come from 1Password's `Fleet` vault: the `password` field of `Pi-hole`, `Cloudflare`, `NUT: Pie`, `NUT: Minion` and `Arcane: Pie`. Don't rename them. Minion reads them with a service account that only sees that vault. Its token is in `~/.config/op/fleet-token` (`chmod 600`)
- **Backup**: Minion's nightly backup also fetches Pie's keys and settings to `~/Stacks/pie-backup/pie.tar.gz` and sends them to Hetzner with the tag `pie`
- **Reinstall**: use another DNS server until Pie is back. Write Raspberry Pi OS Lite (64-bit) with Raspberry Pi Imager: host name `Pie`, user `pie`, SSH with both public keys, no Wi-Fi. Allow sudo once on Pie:
  ```sh
  echo 'pie ALL=(ALL) NOPASSWD: ALL' | sudo tee /etc/sudoers.d/010_covenant && sudo chmod 440 /etc/sudoers.d/010_covenant
  ```
  Then on Minion. `restore` brings back the SSH host keys and Tailscale's identity from the backup:
  ```fish
  ansible-playbook ansible/site.yml --limit Pie --tags all,restore -e '{"ansible_ssh_common_args":"-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"}'
  ```
- **Arcane agent**: its token works once. After a reinstall, make a new one in Arcane (`Agents → Add Agent`), replace it in `Arcane: Pie` before running the playbook and remove the old agent
- **New `ile.me` name**: add it to `FTLCONF_dns_hosts` in Pi-hole's `compose.yaml` and a `handle` block to the Caddyfile, then run the playbook with `--tags stacks`
- **Terminal**: the same fish and prompt as on the Macs, copied from `tools/`. After changing them, commit and run the playbook with `--tags terminal`
- **New Caddy version**: change it in the `Dockerfile` (twice), `compose.yaml` and `host_vars/Pie.yml`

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

- Steps that need sudo (fish as the login shell, Minion's power settings and UPS client) don't run after `git pull`. Run the playbook by hand with `--ask-become-pass`
- `git pull` also resets macOS settings to what's in `macos_defaults`, and empties the Dock. Change settings in the repo, not only in System Settings
- Taking a launch agent off `launch_agents` doesn't remove it automatically!
  - unload with `launchctl bootout gui/(id -u)/<label>` and delete its link from `~/Library/LaunchAgents`
- Ghostty doesn't pick up config changes by itself, reload with `Cmd+Shift+,`
- The menu bar settings are undocumented numbers, so a macOS update might break them
- `tools/ansible/ansible.fish` hides Ansible's `DSA is deprecated` warning. It comes from Ansible's own code, not from our keys. Remove when fixed
- `com.tailscale.up` exists because the Tailscale app [doesn't reconnect after login - tailscale#21092](https://github.com/tailscale/tailscale/issues/21092). Remove when fixed.

## Credits

Props to [Catppuccin](https://catppuccin.com) for themes and colors 💜
