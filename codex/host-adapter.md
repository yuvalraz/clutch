# Clutch on Codex

The original skills remain the source of the procedures. Each Codex wrapper
renders that source with reviewed host adaptations before using it. Resolve the
plugin root from the wrapper's own file path: `codex/skills/<name>/SKILL.md` is
three directories below the root. Never look up another installed copy.

Run `python3 '<plugin-root>/scripts/codex.py' skill <name>` and follow the rendered
procedure. A rendering error means the shared source changed without its Codex
adaptation being reviewed; report it, do not fall back to the raw Claude skill.
Relative source references resolve from `skills/<name>/`, printed by the renderer.

Host rules apply before the shared procedure:

- `/clutch:<name>` in the original means invoke that Clutch skill; use Codex's
  available skill selection/instruction loading. `Skill`, `Bash`, `Read`,
  `Write`, `Grep`, `WebSearch` and `WebFetch` are workflow roles, not guaranteed
  tool names. Use actual available shell, file, search and web tools. A deferred
  connector may be discovered, but a missing connector is unavailable. Preserve
  the original permission and failure behavior; do not pretend an integration ran.
- Use the rendered helper commands for tempo, sprint, budget, status and plugin
  scripts. Every invocation derives **its current** provider `CODEX_THREAD_ID`.
  A child never inherits a parent's state directory from prompt text. Explicit
  `helper --session-id <full-id>` and `run --session-id <full-id>` are available
  for deliberate headless calls and tests. Rendering is stateless; `skill`
  accepts no identity override. A headless caller may instead set its current
  `CODEX_THREAD_ID` environment for every rendered helper call.
  Missing identity means state is unavailable, never a legacy/peer fallback.
  Pool files, brain, rituals and worklog are deliberately shared. Record an
  uninvited line with `python3 '<plugin-root>/scripts/codex.py' helper emit`;
  a nonzero result means do not spend that line. Do not write a legacy budget file.
- Codex 0.174.0's ordinary shell PostToolUse payload lacks trustworthy exit
  metadata. For repeat-red feedback run tests as
  `python3 '<plugin-root>/scripts/codex.py' run -- <runner argv...>`.
  It executes argv directly and preserves the real return code. Ordinary shell
  commands receive no automatic repeat-red detection; no output-text parsing
  or failure-count claim substitutes for the runner.
  For cc10x heavy checks, compose `heavy_check → Clutch run → test command`:
  cc10x's `tools/heavy_check.py` wraps this runner, so admission and configuration
  failures stay outside repeat-red feedback while admitted tests still use it.
  Follow [cc10x's test-process guidance](https://github.com/yuvalraz/cc10x/blob/branded-cc10x/plugins/cc10x/skills/agent-common/SKILL.md#test-process-discipline).
  Standalone Clutch keeps the direct runner above.
- Codex's hot-action hook denies the matched command. It cannot reproduce
  Claude's one-keypress ask. A user who decides to proceed can manually disable
  that specific Clutch hook in `/hooks`, authorize and retry the intended action,
  then re-enable it. Never do this for them, store an approval token, or treat
  prior authorization as permission to change hook controls.
- No Claude cron registry, automatic background watch, beat or sweep exists
  here. `watch`, `beat`, `ops tick` and `ops re-sweep` can run once when requested.
  Skip original instructions to arm/delete recurring tasks unless the user has
  separately chosen a supported host scheduler and identified the exact owned
  task. Never claim a background process or hook starts a future Codex turn.
  Starting ops may record the current session for a later manual beat; that
  record creates no schedule. The `armed` sweep's read-only bounds still apply
  when explicitly requested.
- `AskUserQuestion` means the actual available question UI, or one concise text
  question when unavailable. Do not invent the Claude UI's exact option limits.
  Preserve the user's answer and the original once-only/ignored-ask rules.
- Claude fork/background metadata does not dispatch a Codex agent. For an
  explicitly requested daydream/dream-spark/fomo pass, use actual available
  native delegation with only the pass inputs and its rendered procedure.
  Use the session's configured model; Claude's `sonnet` name is not a Codex model
  selection. Without delegation/background support, identify a synchronous
  pass and run the same procedure in the foreground. Never report imaginary
  independent work. Auto-engaged fomo still banks only, with no extra pass.
- Session title changes and Claude transcript parsing are unavailable in this
  adapter. Existing titles are left alone. An `ArtifactData` step needs that
  actual connected capability; otherwise follow the original explicit failure
  path, keeping any local record honest.

These are host translations, not permission to send messages, merge changes,
publish pages or schedule jobs outside the user's requested scope.
