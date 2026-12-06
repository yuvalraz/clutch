---
name: review
description: "Put the session in review mode. Engage espresso, load your review conventions, then close one PR at a time, offering a new convention the moment a call implies one."
---

# Review on Codex

Use ONLY when the user explicitly asks for review mode ("review mode", "clutch review") or when /clutch:intent hands off after a "review" answer. A passing "review this" mid-session is not a trigger, and a request to review a named PR outside review mode is not a trigger.

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/review/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill review
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
