---
name: dream
description: "A full consolidation pass over the auto-memory brain — read everything, report what holds and what drifted, prune, and hand back a shorter index."
---

# Dream on Codex

Use when the user says "dream", "consolidate the brain", "clean up memory", "dream pass".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/dream/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill dream
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
