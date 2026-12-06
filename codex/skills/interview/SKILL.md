---
name: interview
description: "Batch-interview the user to fill the gaps the auto-memory brain doesn't know it has, then route the answers into memory."
---

# Interview on Codex

Use when the user says "interview me", "fill the gaps", "what don't you know about me".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/interview/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill interview
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
