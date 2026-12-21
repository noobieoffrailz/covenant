#!/bin/bash
set -euo pipefail
# Nightly backup to the Hetzner Storage Box: Immich (photos + database dump) and
# Jellyfin's own data (users, watch history, library settings), as separate snapshots
export PATH="$HOME/.orbstack/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

DATA="/Volumes/Immich"
DUMP="$DATA/db-backups/db_backup.sql"
# The Storage Box address is in ~/.config/restic/repository, not here: this repo is public
RESTIC=(restic
  --repository-file "$HOME/.config/restic/repository"
  --password-file "$HOME/.config/restic/password"
  -o "sftp.args=-i $HOME/.ssh/hetzner")

echo "=== $(date '+%Y-%m-%d %H:%M:%S') ==="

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

# Vanhat snapshotit: 7 päivittäistä, 4 viikoittaista, 12 kuukausittaista.
"${RESTIC[@]}" forget --keep-daily 7 --keep-weekly 4 --keep-monthly 12

# Tilan vapautus vain sunnuntaisin, koska se on raskas.
if [ "$(date +%u)" = "7" ]; then
  "${RESTIC[@]}" prune
fi
