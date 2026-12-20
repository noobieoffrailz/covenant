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

**Launch agents**

- put the plist in `macos/LaunchAgents/` and add its name to `launch_agents`, either in `ansible/group_vars/macs.yml` (every machine) or in a machine's `host_vars`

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
