---
name: morning
description: "Open the day at your own anchor — focus check, deep ping, one divergent beat, one quick win, day prep — read from ~/.clutch/rituals.md."
---

# Morning on Codex

Use when the user says "/clutch:morning", "run the morning routine", "open the day", or "morning ritual".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/morning/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill morning
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
