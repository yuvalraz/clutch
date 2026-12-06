---
name: retrace
description: "Walk back a fast session and hand back a map of what actually happened."
---

# Retrace on Codex

Use when the user says "what did we just do", "what did we build", "I've lost track", "wait, what just happened", "I'm lost", or "reorient me".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/retrace/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill retrace
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
