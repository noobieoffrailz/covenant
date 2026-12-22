#!/bin/bash
set -euo pipefail
# Nightly backup to the Hetzner Storage Box, as separate snapshots: Immich (photos +
# database dump), Jellyfin's own data (users, watch history, library settings) and Pie
export PATH="$HOME/.orbstack/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

DATA="/Volumes/Immich"
DUMP="$DATA/db-backups/db_backup.sql"
RESTIC=(restic -o "sftp.args=-i $HOME/.ssh/hetzner")

echo "=== $(date '+%Y-%m-%d %H:%M:%S') ==="
# Also when something fails. status/status.py reads both lines
trap 'echo "=== exit $? ==="' EXIT

# Restic's password and the Storage Box address come from 1Password's Fleet vault. Tried for
# five minutes in case the network is down. Not through varlock: macOS gives the drive
# permission to the program launchd starts, and that has to stay /bin/bash
fleet() {
  local try
  for try in 1 2 3 4 5; do
    "$HOME/Development/covenant/ansible/fleet.sh" "$@" && return
    sleep 60
  done
  echo "Can't read \"$1\" from 1Password, nothing was backed up" >&2
  return 1
}
RESTIC_PASSWORD="$(fleet "Hetzner: Restic")"
RESTIC_REPOSITORY="$(fleet "Hetzner: Restic" url)"
export RESTIC_PASSWORD RESTIC_REPOSITORY

# Tietokannan dump. Ensin väliaikaiseen tiedostoon, jotta epäonnistunut dump ei tyhjennä edellistä.
docker exec immich_postgres pg_dumpall --clean --if-exists --username=postgres > "$DUMP.tmp"
mv "$DUMP.tmp" "$DUMP"

"${RESTIC[@]}" backup "$DATA" \
  --host Minion \
  --exclude "$DATA/thumbs" \
  --exclude "$DATA/encoded-video" \
  --exclude "$DATA/.Spotlight-V100" \
  --exclude "$DATA/.fseventsd" \
  --exclude "$DATA/.Trashes"

# Jellyfinin omat tiedot omana snapshotinaan (tagi jellyfin). Videot ovat /Volumes/Mediassa,
# eivät tässä. Tietokannasta otetaan ensin eheä kopio db-backup-kansioon, koska Jellyfin on käynnissä.
# Palautus: sulje Jellyfin, poista data/jellyfin.db-wal ja -shm, ja kopioi db-backup/jellyfin.db data-kansioon.
JF="$HOME/Library/Application Support/jellyfin"
if [ -d "$JF" ]; then
  mkdir -p "$JF/db-backup"
  rm -f "$JF/db-backup/jellyfin.db.tmp"
  /usr/bin/sqlite3 -bail -cmd ".timeout 30000" "$JF/data/jellyfin.db" ".backup '$JF/db-backup/jellyfin.db.tmp'"
  mv "$JF/db-backup/jellyfin.db.tmp" "$JF/db-backup/jellyfin.db"

  "${RESTIC[@]}" backup "$JF" \
    --host Minion \
    --tag jellyfin \
    --exclude "$JF/data/jellyfin.db*" \
    --exclude "$JF/cache" \
    --exclude "$JF/transcodes" \
    --exclude "$JF/data/transcodes" \
    --exclude "$JF/log"
fi

# Pie: what can't be made again from the repo and 1Password (SSH host keys, Tailscale's
# identity), and the settings in use. pie.tar.gz is also what the `restore` role reads.
# If Pie doesn't answer, everything else is still backed up and the script fails at the end
PIE="$HOME/Stacks/pie-backup"
pie_failed=0
mkdir -p "$PIE"
chmod 700 "$PIE"
# tar returns 1 when a file changes while it's read, which is fine here. Pie's shell is
# fish, so this runs in sh
if (umask 077; ssh -o BatchMode=yes -o ConnectTimeout=15 pie \
  "sudo sh -c 'tar czf - --exclude=\"pihole-FTL.db*\" /etc/ssh /etc/nut /var/lib/tailscale /home/pie/.ssh/authorized_keys /home/pie/Stacks; [ \$? -le 1 ]'" \
  > "$PIE/pie.tar.gz.tmp") && tar tzf "$PIE/pie.tar.gz.tmp" var/lib/tailscale/tailscaled.state > /dev/null; then
  mv "$PIE/pie.tar.gz.tmp" "$PIE/pie.tar.gz"
  "${RESTIC[@]}" backup "$PIE/pie.tar.gz" --host Minion --tag pie
else
  echo "Pie's backup failed" >&2
  rm -f "$PIE/pie.tar.gz.tmp"
  pie_failed=1
fi

# Vanhat snapshotit: 7 päivittäistä, 4 viikoittaista, 12 kuukausittaista.
"${RESTIC[@]}" forget --keep-daily 7 --keep-weekly 4 --keep-monthly 12

# Tilan vapautus vain sunnuntaisin, koska se on raskas.
if [ "$(date +%u)" = "7" ]; then
  "${RESTIC[@]}" prune
fi

exit "$pie_failed"
