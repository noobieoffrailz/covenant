---
name: fleet-backup
description: "Check the nightly backup to Hetzner, run it, or restore something from it (Immich photos or database, Jellyfin, Pie). Use when Iivo asks about backups or something was lost."
---

Read `docs/backup.md` in `~/Development/covenant`. The commands run on Minion.

- restore to a temporary folder first and compare
- ask Iivo before restoring on top of data that's in use
- ask Iivo before using `forget`, `prune`, `key` or `unlock`
