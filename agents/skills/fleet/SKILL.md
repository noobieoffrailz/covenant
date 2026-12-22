---
name: fleet
description: "Overview of Iivo's machines (Minion, Pie, Compooter, Upbook) and the rules for changing them. Use for any question or task about the home setup, homelab, Covenant, or when it's unclear which machine is meant."
---

Everything is in the Covenant repo, `~/Development/covenant`.

1. read `AGENTS.md`
2. read the right file in `docs/`

For "is everything ok?", run on Minion: `/usr/bin/python3 ~/Development/covenant/status/status.py --json`. It covers Minion and Pie, and `problems` lists what needs attention.

The machines can only be reached from Minion and Compooter. If you're somewhere else, say so instead of guessing.
