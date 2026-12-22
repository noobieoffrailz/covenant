---
name: fleet-add-service
description: "Add a new service or container to Minion or Pie, with an ile.me address, secrets and backup. Use when Iivo wants to install or self-host something."
---

Read `AGENTS.md`, `docs/minion.md` and `docs/network.md` in `~/Development/covenant`.

Services go to Minion. Pie is only for the network and the UPS.

1. **Stack**: `machines/Minion/Stacks/<name>/compose.yaml`
   - data in `~/Stacks/<name>/` as a bind mount. `docker prune` can delete volumes
   - if an update can break data, use a fixed version instead of `latest`
2. **Secrets**: `.env.schema` and `:?start with varlock` in `compose.yaml`, same as in Immich's stack
   - ask Iivo to create the 1Password item `<Service>: <what>` in `Fleet`, value in the `password` field
3. **Address**: see "New `ile.me` address" in `docs/pie.md`
4. **Backup**: if losing the data would matter, add it to `backup.sh`. If you leave it out, tell Iivo
5. **Status**: add the service, its containers and manual steps to `status/machines/Minion.json`, and the address to `Pie.json`
6. **Docs**: address to `docs/network.md`, manual steps to `docs/minion.md`
7. apply to Minion and start the stack
8. apply to Pie with `--tags stacks`
9. check that the address opens
