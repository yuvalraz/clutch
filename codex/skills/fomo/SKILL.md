---
name: fomo
description: "Bank a link or a thought in one line, then return. Fired explicitly, a background pass also reads it, cross-references the pool, and hands back the gist; auto-engaged on a mid-task tangent it banks only and never reports back."
---

# Fomo on Codex

Use when the user says "fomo", "capture this", "save this link", "note this for later", "oh wait, idea", "tab I can't close", or jumps to an unrelated idea mid-task.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/fomo/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill fomo
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
