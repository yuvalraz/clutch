---
name: eod
description: "Close the day at your own anchor — mini-retro over today's focuses, set tomorrow's, one fun slot, close-out — read from ~/.clutch/rituals.md."
---

# Eod on Codex

Use when the user says "/clutch:eod", "run the end-of-day routine", "close the day", or "evening retro".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/eod/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill eod
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
