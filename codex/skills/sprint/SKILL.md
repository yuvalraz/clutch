---
name: sprint
description: "Run a fixed 20-minute sprint on one minimal shippable."
---

# Sprint on Codex

Use when the user explicitly asks for a timebox: "sprint", "timebox", "give me 20 minutes", or "set a clock".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/sprint/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill sprint
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
