# Minion

Mac mini M6, always on, no display. Runs:

- Immich and Arcane in OrbStack (`~/Stacks/`)
- Jellyfin as a normal app
- nightly backup, see [backup.md](backup.md)
- agents. Minion can reach Pie and push to GitHub

## Day to day

**Drives**
- `/Volumes/Immich`: photos
- `/Volumes/Media`: movies and shows
- `~/Stacks/immich/postgres`: Immich's database, on the internal drive

**Stacks**
- start with [varlock](https://varlock.dev), it gets the secrets from 1Password: `varlock run -- docker compose up -d`
- the secrets are listed in `.env.schema`, there are no `.env` files
- restarting works in Arcane, but redeploying or updating stops with `start with varlock`
- only long-running services go to `~/Stacks/`, and their logs to `~/Stacks/<stack>/logs/`

**New Immich version**
1. read the release notes
2. before a major version, update the phone apps
3. change `IMMICH_VERSION` in `.env.schema` and apply it
4. `cd ~/Stacks/immich; and varlock run -- docker compose up -d`

**Jellyfin update**
- an update can remove the Spotlight banner from the web page. Put it back in a terminal on Minion's own screen (Screen Sharing), not over SSH:
  ```fish
  bash ~/.local/bin/abyss-spotlight.sh
  ```
- if it says `Operation not permitted`, allow the terminal in `System Settings → Privacy & Security → App Management` and run it again
- check: `grep -c data-abyss-spotlight /Applications/Jellyfin.app/Contents/Resources/jellyfin-web/index.html` → `1`, and the banner shows at `https://mov.ile.me`
- remove it with `--remove`

**Status**
- `cs` shows the status of Minion and Pie: what doesn't work, updates, disks, backup and undone manual steps
- it's also saved every hour to `~/.local/state/covenant/status/<Name>.json`
- what's checked is in `status/machines/<Name>.json`

## Gotchas

- If something hangs without an error, check Minion's screen with Screen Sharing. macOS might be asking for access to a drive, or to open a downloaded app
- After a restart everything comes back in about a minute, no login needed

## Setup by hand

> [!TIP]
> Allow the apps to open when macOS says they were downloaded from the internet

Minion doesn't have the 1Password app, get the secrets from the MacBook.

### Basics

1. **Automatic login** as `minion`: `System Settings → Users & Groups → Automatically log in as`
   - check: `defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser` → `minion`
2. **FileVault off**, needed for automatic login: `System Settings → Privacy & Security → FileVault`
   - check: `fdesetup status` → `FileVault is Off.`
3. **Remote Login**: `System Settings → General → Sharing → Remote Login`
   - check: `sudo systemsetup -getremotelogin` → `Remote Login: On`
4. **Screen Sharing**: `System Settings → General → Sharing → Screen Sharing`
   - check: `sudo launchctl print system/com.apple.screensharing | grep -m1 state` → `running`
5. **Router** (`http://192.168.1.1 → Local Network → Static leases`): Minion → `192.168.1.233`
   - take the MAC address from the router's Devices list, `ifconfig` can show `02:00:00:00:00:00`
6. **UPS**: the playbook installs the NUT client, but not its password. In `/opt/homebrew/etc/nut/upsmon.conf` (`sudo vim`), replace `{{ UPSMON_PASSWORD }}` with the password from `NUT: Minion` (1Password), then:
   ```fish
   sudo launchctl kickstart -k system/org.networkupstools.upsmon
   ```
   - check: `ps aux | grep [u]psmon` → two processes, `root` and `nobody`
   - don't use `brew services start nut`, it starts a second, useless `upsmon`
7. **Power test** (not done yet): shut Minion down, unplug it for 10 s and plug it back in
   - if it doesn't start by itself, set `autorestart: 1` in `ansible/host_vars/Minion.yml` and run the playbook with `--ask-become-pass`

### Docker, Immich and backups

1. **OrbStack**: open it once, choose Docker, turn on "Start at login" and set the memory limit to 8 GB
2. **Immich drive** (WD 2 TB), only when it's new: `diskutil eraseDisk APFS Immich GPT diskN`, then `sudo mdutil -i off /Volumes/Immich`
3. **Privacy & Security**:
   - `Files & Folders → OrbStack → Removable Volumes`, otherwise Immich hangs at startup without an error
   - `Full Disk Access` for `/bin/bash` (not single folders), so the backup can read the drive. The first scheduled run also asks for this on Minion's screen
4. **SSH keys**, without a passphrase:
   ```fish
   ssh-keygen -t ed25519 -f ~/.ssh/github -N "" -C Minion   # public key to GitHub
   ssh-keygen -t ed25519 -f ~/.ssh/pie -N "" -C Pie
   ssh-keygen -t ed25519 -f ~/.ssh/hetzner -N "" -C Minion
   ```
   Then on the MacBook:
   ```fish
   ssh minion 'cat ~/.ssh/pie.pub' | ssh pie "sh -c 'cat >> ~/.ssh/authorized_keys'"
   ```
   And on Minion, with the Storage Box's address and password from 1Password:
   ```fish
   cat ~/.ssh/hetzner.pub | ssh -p 23 <user>@<user>.your-storagebox.de install-ssh-key
   ```
5. **1Password token**: put the service account's token in `~/.config/op/fleet-token` (`chmod 600`). It only sees the `Fleet` vault
   - items: `Immich: Database`, `Arcane: Encryption key` and `Hetzner: Restic`. The value is in the `password` field, don't rename them
   - the URL of `Hetzner: Restic` is the Storage Box: `sftp://<storage box>:23/`
   - check: `~/Development/covenant/ansible/fleet.sh "Hetzner: Restic" > /dev/null; and echo ok`
6. **Arcane**: `cd ~/Stacks/arcane; and varlock run -- docker compose up -d`
   - first password: `docker cp arcane:/app/data/initial-admin-password - | tar -xO`, user `arcane`. Change it right away
   - `Images → Registries → Add Registry`, otherwise the update check hits ghcr.io's limit (`toomanyrequests`)
     - type "Generic (Docker / OCI)", URL `ghcr.io`, user `noobieoffrailz`
     - token is in Arcane's 1Password item. To make a new one, use a **classic** GitHub token with only `read:packages` and no expiry. Fine-grained tokens don't work
7. **Immich**: `cd ~/Stacks/immich; and varlock run -- docker compose up -d`, or restore it from the backup
8. **Backup**: the playbook schedules it for 3:00. Run it once and check that the last exit code is 0:
   ```fish
   launchctl kickstart gui/(id -u)/local.minion.immich-backup
   launchctl print gui/(id -u)/local.minion.immich-backup | grep "last exit"
   ```

### Jellyfin

1. **Media drive** (WD 5 TB), only when it's new: `diskutil eraseDisk APFS Media GPT diskN`, then `sudo mdutil -i off /Volumes/Media`
2. **First launch**: open Jellyfin once
3. **Start at login**: `System Settings → General → Login Items → Open at Login → Jellyfin`
4. **Drive permission**: on the first library scan, allow access to the external drive (Removable Volumes), otherwise the libraries stay empty
5. **Setup wizard** at `http://minion:8096`:
   - admin user from 1Password
   - libraries: **Movies** (`/Volumes/Media/Movies` and `/Volumes/Media/Documentaries`) and **Shows** (`/Volumes/Media/Series`)
   - metadata: English, Finland
   - "Allow remote connections" on, automatic port mapping off
6. **Hardware transcoding**: `Dashboard → Playback → Transcoding`: Apple VideoToolbox, every hardware decoding codec on, hardware encoding on, "Allow encoding in HEVC format" on
7. **Apple TV**: Infuse → Add Media Server → Jellyfin, address `192.168.1.233`, port `8096`
   - use the IP instead of `mov.ile.me`, so it works even if Pie is down
8. **Spotlight banner**: see "Jellyfin update" above. The Abyss theme itself is in `Dashboard → Branding → Custom CSS` and comes back with the backup

For folder and file names, see [media.md](media.md)

### Remote control of agents

**T3 Code** is the primary way to control agents remotely.

1. On Minion, run `t3 up`, choose only **T3 Connect**, and sign in. It runs as a background service; keep the T3 Code app closed on Minion.
2. Add the project on Minion: `t3 project add ~/Development/covenant`
3. On the MacBook and iPhone, sign in with the same T3 account, choose **Minion** as the machine, and set permissions to **Auto**.
4. In `Settings → Sharing & access → Minion`, turn on **Require approval for new devices** and **Publish agent activity**.
5. If T3 reports that it "does not support database migration", update the Homebrew-installed command with `brew upgrade --cask t3-code-cli`. The service updates itself, but the `t3` command comes from Homebrew.
6. Pie does not need its own T3 setup; manage it from Minion.

**Backup: Claude and ChatGPT**

1. **Claude**: `Settings → Claude Code → Use Remote Control from your phone and other devices → Continue and start new sessions`, Folders: `~/Development/covenant`
   - "Require trusted devices" is on in the Claude account's settings
2. **ChatGPT**: `Settings → Connections → Control this Mac or PC`, pair the iPhone with the QR code
   - on the MacBook: `Settings → Connections → Control other devices`
3. **Computer Use** and the **Chrome extension** stay off
4. **Start at login**: both apps have to be open, add them to `System Settings → General → Login Items → Open at Login`
5. **Local Network**: allow it for Claude when macOS asks on Minion's screen, otherwise agents can't reach Pie (`No route to host`)
