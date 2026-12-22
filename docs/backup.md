# Backup

Minion runs `~/Stacks/immich/backup.sh` every night at 3:00. It sends everything to the Hetzner Storage Box with `restic`, and keeps 7 daily, 4 weekly and 12 monthly backups.

| Tag | What's in it |
|---|---|
| no tag | Immich's photos and database, without thumbnails |
| `jellyfin` | Jellyfin's users, watch history and settings |
| `pie` | Pie's SSH host keys, Tailscale identity and settings |

Not included:
- movies and shows, see [media.md](media.md)
- anything that's in this repo or 1Password

> [!IMPORTANT]
> The backups can't be opened without the password in `Hetzner: Restic` (1Password)

## Check

On Minion:

```fish
launchctl print gui/(id -u)/local.minion.immich-backup | grep "last exit"
grep -E "^===|saved|rror|failed" ~/Stacks/immich/logs/backup.log | tail -6
```

The exit code should be 0, and the newest snapshots from last night.

To run the backup by hand:

```fish
launchctl kickstart gui/(id -u)/local.minion.immich-backup
```

## Restore

On Minion, set up `restic` first:

```fish
set -x RESTIC_PASSWORD (~/Development/covenant/ansible/fleet.sh "Hetzner: Restic")
set -x RESTIC_REPOSITORY (~/Development/covenant/ansible/fleet.sh "Hetzner: Restic" url)
alias rr 'restic -o sftp.args="-i $HOME/.ssh/hetzner -o IdentitiesOnly=yes"'
rr snapshots --host Minion
```

**One file**
- `rr dump <snapshot> <path> > <file>`

**Immich's database**
- the dump is `/Volumes/Immich/db-backups/db_backup.sql` in the snapshot
- follow Immich's own restore guide
- `current user cannot be dropped` and `role "postgres" already exists` are normal

**Jellyfin** (not tested yet)
1. quit Jellyfin
2. restore the `jellyfin` snapshot
3. in `~/Library/Application Support/jellyfin`, delete `data/jellyfin.db-wal` and `data/jellyfin.db-shm`
4. copy `db-backup/jellyfin.db` to `data/`

**Pie**
- see "Reinstall" in [pie.md](pie.md)
