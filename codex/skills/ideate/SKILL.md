---
name: ideate
description: "Put the session in divergent mode — load the pool, engage ballmer, hold anti-convergence for everything that follows."
---

# Ideate on Codex

Use ONLY when the user explicitly asks to ideate ("ideate", "divergent mode", "let's explore") or when /clutch:intent hands off after an "ideate" answer. A passing mention of exploring mid-conversation is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/ideate/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill ideate
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
