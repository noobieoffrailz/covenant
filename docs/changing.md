# Changing the setup

## New machine

Add these, all named after `hostname -s` (case-sensitive):

- an entry in `ansible/inventory.yml`
- `ansible/host_vars/<Name>.yml`
- `tools/fish/config/machines/<Name>.fish`
- `status/machines/<Name>.json`

`<Name>.yml` and `<Name>.fish` set the same profile. It picks the `Brewfile` sections.

## Development folders

The playbook creates these in `~/Development/`:

- `projects/`: own projects (Compooter and Minion)
- `work/`: work projects (Upbook). The only folder where git uses the work identity
- `sandbox/`: one-off tests, can be deleted at any time

Folders for every Mac are in `macos_directories` in `ansible/group_vars/macs.yml`, folders for one machine in `machine_directories` in its `host_vars`. Taking a folder off the list doesn't delete it.

## Status checks

`status/machines/<Name>.json` has what `cs` checks on each machine:

- `services`: a `url` that should answer, or a `check` command that should exit with 0
- `containers`: names of the containers that should be running
- `steps`: things done by hand. Without a `check`, it's always listed as "check by hand"

Checks only read. They can't use `sudo` or ask for anything.

## New tool

- make a `tools/<tool>/` folder with a `config/` folder, a `<tool>.fish`, or both
- the `.fish` file also has to be added to the list in `config.fish`

## Files for one machine

- put them in `machines/<Name>/`, at the same path as in the home folder
- they're copied instead of symlinked, so that Docker containers can read them
- edit them only in the repo. The playbook overwrites changed copies, and saves the old one next to it with a timestamp

## Launch agent

- put the plist in `macos/LaunchAgents/` and add its name to `launch_agents`, either in `ansible/group_vars/macs.yml` (every machine) or in a machine's `host_vars`
- if it runs on a schedule, use `scheduled_agents` instead. Otherwise it would run on every `git pull`

## SSH host

- add `home/.ssh/config.d/<host>.tpl`, with secrets as 1Password references like `{{ op://Keys/<item-id>/<field> }}`
- run the post-install step

## macOS setting

- add a line to `macos_defaults` in `ansible/group_vars/macs.yml`

## Themes and colors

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
- `tools/ansible/ansible.fish` hides Ansible's `DSA is deprecated` warning. It comes from Ansible itself. Remove when fixed
- `com.tailscale.up` exists because the Tailscale app [doesn't reconnect after login - tailscale#21092](https://github.com/tailscale/tailscale/issues/21092). Remove when fixed.
