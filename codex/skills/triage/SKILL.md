---
name: triage
description: "Fork a \"task undone\" into its two opposite causes (a flinch at the wall versus never entering awareness) and hand back one immediate action."
---

# Triage on Codex

Use when the user says a task didn't happen and the reason is unclear, "I keep not doing this", "why didn't I do it", or "can't tell if I'm stuck or I forgot". Ask the one disambiguating question first; engage nothing until it is answered; never auto-classify a wall.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/triage/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill triage
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
