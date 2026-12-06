---
name: status
description: "Report whether the Clutch hooks are alive in this repo and this session."
---

# Status on Codex

Use when the user asks "is clutch working", "did the hooks fire", "why is the bell silent", "why no anchor", or as a check right after installing.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/status/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill status
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
