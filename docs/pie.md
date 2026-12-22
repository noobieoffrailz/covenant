# Pie

Raspberry Pi 4 with Raspberry Pi OS Lite. Runs:

- DNS (Pi-hole)
- HTTPS for `*.ile.me` (Caddy)
- Tailscale subnet router
- UPS server (NUT)

The playbook runs on Minion and works over SSH. Only the files Pie needs are copied there:

```fish
ansible-playbook ansible/site.yml --limit Pie
```

## Day to day

**Settings**
- in `machines/Pie/` and `ansible/host_vars/Pie.yml`
- Pi-hole's DNS names are in its `compose.yaml`, they can't be changed in the web interface

**New `ile.me` address**
- add the name to `FTLCONF_dns_hosts` in Pi-hole's `compose.yaml`
- add a `handle` block to the `Caddyfile`
- run the playbook with `--tags stacks`

**New Caddy version**
- change it in the `Dockerfile` (twice), `compose.yaml` and `host_vars/Pie.yml`
- run the playbook with `--tags stacks`

**Terminal**
- same fish and prompt as on the Macs, copied from `tools/`
- after changing them, commit and run the playbook with `--tags terminal`

## Secrets

Minion reads these from the `Fleet` vault in 1Password. The value is in the `password` field, don't rename the items:

- `Pi-hole`
- `Cloudflare`
- `NUT: Pie`
- `NUT: Minion`
- `Arcane: Pie`

The token for the vault is on Minion, see [minion.md](minion.md).

## Backup

Minion's nightly backup copies Pie's keys and settings to `~/Stacks/pie-backup/pie.tar.gz`, and sends them to Hetzner with the tag `pie`.

## Reinstall

> [!NOTE]
> DNS doesn't work while Pie is down. Use another DNS server until it's back.

1. write Raspberry Pi OS Lite (64-bit) with Raspberry Pi Imager:
   - host name `Pie`, user `pie`
   - SSH with both public keys
   - no Wi-Fi
2. on Pie, allow sudo:
   ```sh
   echo 'pie ALL=(ALL) NOPASSWD: ALL' | sudo tee /etc/sudoers.d/010_covenant && sudo chmod 440 /etc/sudoers.d/010_covenant
   ```
3. in Arcane, make a new agent (`Agents → Add Agent`) and remove the old one. Put the new token in `Arcane: Pie`, the old one only works once
4. on Minion, run the playbook with `restore`. It brings back the SSH host keys and Tailscale's identity from the backup:
   ```fish
   ansible-playbook ansible/site.yml --limit Pie --tags all,restore -e '{"ansible_ssh_common_args":"-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"}'
   ```

## Gotchas

- The shell is fish, so scripts sent over SSH need `sh -c`
- Pie doesn't use its own Pi-hole or Tailscale's DNS, so it starts even when they're down
- If the UPS driver doesn't connect: `sudo udevadm control --reload-rules && sudo udevadm trigger`
