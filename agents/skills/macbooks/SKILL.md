---
name: macbooks
description: "Prepare changes to Iivo's MacBooks (Compooter and Upbook): Homebrew packages, dotfiles, macOS settings. Use when an app, tool or setting should change on them."
---

Read `AGENTS.md` and `docs/changing.md` in `~/Development/covenant`.

- packages are in `Brewfile`, by machine
- macOS settings are in `ansible/group_vars/macs.yml`
- make the change in the repo. Iivo applies it with `git pull`, and `bx` for packages
- Upbook is a work machine. No OrbStack (not licensed for work) or anything from the home services
