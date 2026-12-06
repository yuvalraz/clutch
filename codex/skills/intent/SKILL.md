---
name: intent
description: "Declare the session's focus, build, ideate, ops, review, or investigate, and engage the matching gear and posture."
---

# Intent on Codex

Use ONLY when the user answers the session-start intent question (a plain "build", "ideate", "ops", "review", or "investigate" counts as an answer, and so does a plain "go" or "yes" when the question named a likely focus) or explicitly asks to set the session's focus. A passing mention of building, ideating, operations, reviewing, or investigating mid-conversation is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/intent/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill intent
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
