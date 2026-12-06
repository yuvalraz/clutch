---
name: spark
description: "Run the divergent chain-reaction protocol — ignition, ping-pong hops, cool-down with trace-back."
---

# Spark on Codex

Use when the user says "spark", "riff on this", or "chain reaction".

Read [the Codex host adapter](../../host-adapter.md) first. It defines the supported runner, session, scheduling and delegation behavior before the original procedure.

Resolve `<plugin-root>` from this file's own `codex/skills/spark/SKILL.md` path (three directories above this file's directory). Run:

```sh
python3 '<plugin-root>/scripts/codex.py' skill spark
```

Follow the rendered procedure with the user's arguments. Its helpers resolve the current thread on each invocation. If rendering fails, report it; do not execute the unadapted Claude source or load another installed copy.
