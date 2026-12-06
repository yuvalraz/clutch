---
name: investigate
description: "Put the session in investigate mode. Engage craft, take one pointer, read the evidence read-only, speak findings each tied to evidence, then close by a reply on a yes or a handoff to build."
---

# Investigate on Codex

Use ONLY when the user explicitly asks for investigate mode ("investigate mode", "clutch investigate") or when /clutch:intent hands off after an "investigate" answer. A passing "look into this" or "why is this" mid-session is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/investigate/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill investigate
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
