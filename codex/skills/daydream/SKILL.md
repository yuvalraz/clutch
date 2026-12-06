---
name: daydream
description: "Whisper a fragment mid-focus; a background pass runs 3–5 associative hops and banks the result without breaking your flow."
---

# Daydream on Codex

Use when the user says "daydream", "hold this thought", or "something connects".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/daydream/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill daydream
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
