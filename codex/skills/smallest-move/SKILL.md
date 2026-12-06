---
name: smallest-move
description: "Name one smallest legal move when work stalls, stated as an ignorable recognition line rather than a demand."
---

# Smallest Move on Codex

Use when the user is stuck at starting or resuming (not on a technical problem they are actively working), says the task is too big or overwhelming and hesitates, can't start because there is no obvious first step, or asks "where do I even start" or "I don't know where to begin". A known step with no ignition belongs to ignite. Route on a real stall in the current work, not a quoted or rhetorical one.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/smallest-move/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill smallest-move
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
