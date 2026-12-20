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
- pause for 1Password, then run the post-install step (see below)

### Post-install

> [!NOTE]
> **Post-install** never runs on its own, not even after `git pull`. This is so that 1Password won't keep asking for Touch ID.

Some things need secrets from 1Password, like the SSH host configs. Near the end, the installation process stops and asks you to:

1. sign in to 1Password
2. in `Settings → Developer` turn on:
   - "Use the SSH Agent"
   - "Integrate with 1Password CLI"
3. in macOS `System Settings → Privacy & Security → Files & Folders`, turn on "Data shared by 1Password" for every terminal you use, then quit and reopen them (macOS 27 and later)
   - without this `op` says "No accounts configured for use with 1Password CLI"
4. return to the terminal and press Enter (if you had to reopen it, run the post-install command below instead)

Machines without 1Password skip this.

If you skip it (`s`), run it later:

```fish
ansible-playbook ansible/site.yml --limit (hostname -s) --tags post-install
```

#### Post-post-install

- **Log out and back in**: this will apply rest of the changes
- **Tailscale**: sign in, and enable "CLI Integration"
  - Settings → CLI Integration → "Add Now"
- **System Preferences**:
  - allow "Accessibility" for installed apps
  - update "Battery" charge limit

## Day to day

- **Local changes**: everything is symlinked, so changes are reflected instantly
- **Remote changes**: a git hook re-runs the playbook automatically after `git pull`
- **New packages**: add to the right section in `Brewfile` (every machine / machines with a screen / one machine), followed by `brew bundle`.

To run the playbook by hand (add `--ask-become-pass` if it needs sudo):

```fish
ansible-playbook ansible/site.yml --limit (hostname -s)
```

## Additions

**New machines**
Every machine needs three things, all named after `hostname -s`:

- an entry in `ansible/inventory.yml`
- `ansible/host_vars/<Name>.yml`
- `tools/fish/config/machines/<Name>.fish`

`profile` in `host_vars` and `MACHINE_PROFILE` in the fish file must match. The profile also picks the `Brewfile` sections and the git identity, `tools/git/config/profiles/<profile>.profile`.

**`Minion` (headless Mac mini)**
- no 1Password: the post-install step is skipped, and git uses GitHub over HTTPS instead of SSH
- gets only the command line tools, AI tools, Ardia, Ghostty, Rex, Tailscale and NUT
- not in this repo: sleep and login settings, and the NUT client (`/opt/homebrew/etc/nut/upsmon.conf` and its LaunchDaemon)

**New tools**
- make a `tools/<tool>/` folder with a `config/` folder, a `<tool>.fish`, or both
- the `.fish` file also has to be added to the list in `config.fish`

**Launch agents**
- put the plist in `macos/LaunchAgents/` and add its name to `launch_agents`, either in `ansible/group_vars/macs.yml` (every machine) or in a machine's `host_vars`

**SSH hosts**
- add `home/.ssh/config.d/<host>.tpl`, with secrets as 1Password references like `{{ op://Keys/<item-id>/<field> }}`
- run the post-install step (see Installation → Post-install)

**macOS settings**
- add a line to `macos_defaults` in `ansible/group_vars/macs.yml`

**Themes and colors**
- for shell, see `tools/fish/config/machines/<Name>.fish`
- additionally, see README files for following tools:
  - `tools/eza/config/themes/catppuccin/`
  - `tools/lazygit/config/themes/catppuccin/`

## Gotchas

- Taking a launch agent off `launch_agents` doesn't remove it automatically!
  - unload with `launchctl bootout gui/(id -u)/<label>` and delete its link from `~/Library/LaunchAgents`
- Ghostty reads settings only on launch. If you don't see changes, reload (`Cmd+Shift+,`)
- The menu bar settings are undocumented numbers, so a macOS update might break them
- `com.tailscale.up` exists because the Tailscale app [doesn't reconnect after login - tailscale#21092](https://github.com/tailscale/tailscale/issues/21092). Remove when fixed.

## Credits

Props to [Catppuccin](https://catppuccin.com) for themes and colors 💜
