---
name: ignite
description: "Manufacture a non-fear igniter before a boring or mechanical unit of work the user already understands."
---

# Ignite on Codex

Use when the user names dread at the threshold of starting, "ugh now the tests", "this is tedious", "boring plumbing", or "I know what to do, it's just boring". Not for work already in motion, which is venting rather than a stall.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/ignite/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill ignite
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
