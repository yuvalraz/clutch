---
name: watch
description: "Run one tick of a session's armed watch. Read only the wait loops its tag owns, reply `No change.` when none moved, act on what moved, and remove the watch once none is left."
---

# Watch on Codex

Use ONLY when the prompt is `/clutch:watch @<tag>`, the line a session's armed watch sends, or when a silent check's output, which arrives when a background task ends, holds the line `Run /clutch:watch @<tag> for the moved waits.` Any other mention of watching or waiting, "watch <thing>" in ops included, is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/watch/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill watch
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
