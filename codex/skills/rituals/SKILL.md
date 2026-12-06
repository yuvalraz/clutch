---
name: rituals
description: "One batch interview that captures your day's facts — workdays, focus file, prep commands, integrations — and writes ~/.clutch/rituals.md for the morning and close-of-day anchors."
---

# Rituals on Codex

Use when the user says "/clutch:rituals", "set up my rituals", "set up my morning", or "change my ritual config".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/rituals/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill rituals
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
