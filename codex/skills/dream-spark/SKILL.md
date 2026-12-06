---
name: dream-spark
description: "An unfocused cross-referencing pass over everything the pool holds — what connects that nobody's watching."
---

# Dream Spark on Codex

Use when the user says "dream-spark", "cross-reference the pool", or "stock the cellar".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/dream-spark/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill dream-spark
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
