# Covenant

Settings for multiple computers. Talk to Iivo in Finnish, but keep technical terms in English. Everything in the repo is in English.

- **Minion**: Mac mini, always on. Runs services, backups and agents
- **Pie**: Raspberry Pi. Runs DNS, HTTPS, Tailscale and the UPS. Managed from Minion over SSH
- **Compooter** and **Upbook**: MacBooks. Prepare changes for these, Iivo applies them

Read the right file in `docs/` first: `minion.md`, `pie.md`, `network.md`, `backup.md`, `media.md` or `changing.md`.

## Rules

- Reading logs and status is always ok
- Change settings in this repo, not by hand on a machine. The playbook overwrites manual changes
- Show the change and wait for an ok. After that: commit, push and apply it
- Ask again before anything that causes downtime or can't be undone:
  - restarting Pie (the whole home loses DNS)
  - macOS updates
  - major versions
  - deleting data
- Never print, log or commit secrets. This repo is public
  - secrets are in the `Fleet` vault in 1Password, `ansible/fleet.sh` reads them
  - don't create or edit 1Password items, ask Iivo
- Never delete anything from the G6 drive, `/Volumes/Immich` or `~/Stacks/immich/postgres`
- When giving commands, say which machine they're for. One step at a time
- List manual steps at the end

## Making a change

1. `git pull`. If there are uncommitted changes from somebody else, stop and ask
2. edit, then test with `ansible-playbook ansible/site.yml --limit <Name> --check --diff` (some steps can't be tested)
3. show the diff and wait for an ok
4. commit and push
5. apply it, a push doesn't do that:
   - Minion, on Minion: `ansible-playbook ansible/site.yml --limit Minion --skip-tags sudo`
   - Minion, on Compooter: `ssh minion 'cd ~/Development/covenant; and git pull'`
   - Pie, on Minion: `ansible-playbook ansible/site.yml --limit Pie` (only containers: add `--tags stacks`)
   - sudo steps on Minion need a password, so Iivo runs them: `ansible-playbook ansible/site.yml --limit Minion --tags sudo --ask-become-pass`
6. check that the service works
7. update `docs/` if needed. No dates or history

## Gotchas

- The shell is fish on every machine. Run scripts with `sh -c` or `bash`
- Start containers on Minion with `varlock run -- docker compose up -d`. On Pie the playbook starts them
- `git commit` runs `gitleaks`. If it finds a secret, remove it. Don't skip the check
