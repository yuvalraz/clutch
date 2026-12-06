---
name: tempo
description: "Set or report the session gear. Tempo is the shape of the session, the ratio and rhythm of divergent and convergent pulses plus the checkpoint policy. Five gears: espresso, craft, ballmer, freefall, ferment."
---

# Tempo on Codex

Use when the user says "tempo", "gear", "shift gears", "downshift", "upshift", or names the session shape.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/tempo/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill tempo
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
