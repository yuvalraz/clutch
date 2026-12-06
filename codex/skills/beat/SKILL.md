---
name: beat
description: "Run one beat of an ops session. Read the moves other sessions logged since the last beat and the waits no session's tag owns, reply `No change.` when nothing moved, and name what moved with one smallest move."
---

# Beat on Codex

Use ONLY when the prompt is `/clutch:beat @<tag>`, the line an ops session's armed beat sends, or when a silent check's output, which arrives when a background task ends, holds the line `Run /clutch:beat @<tag>.` Any other mention of a beat or a check-in is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/beat/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill beat
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
