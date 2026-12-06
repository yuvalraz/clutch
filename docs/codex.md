# Clutch in Codex

Clutch ships a native Codex plugin alongside its existing Claude Code plugin.
Both use the same skill procedures, constitution, idea pool, brain, rituals and
worklog. Each host keeps its own session state and runtime controls.

## Install

Requires local Codex with plugin/hooks support (tested with `codex-cli 0.174.0`),
Python 3.8 or later, a POSIX shell and git. Windows requires a compatible POSIX
environment; native PowerShell commands are not supplied.

```sh
codex plugin marketplace add yuvalraz/clutch
codex plugin add clutch@clutch
```

For a local checkout, replace the first command with
`codex plugin marketplace add /absolute/path/to/clutch`.
Restart/reload Codex, select a Clutch skill through its skill chooser, and use
`/hooks` to inspect the four native hook families before trusting them. The
plugin does not modify trust or approval settings. Skills and the runner can
still be used when hooks are disabled; automatic session context requires hooks.

To refresh a Git marketplace, run `codex plugin marketplace upgrade clutch`,
then `codex plugin add clutch@clutch` and review any changed hooks. To remove:

```sh
codex plugin remove clutch@clutch
codex plugin marketplace remove clutch
```

Removing the plugin removes its installed cache, not your `.clutch` data or
Claude installation. Disable individual hooks in `/hooks` for a temporary pause.

## What runs

All 23 Clutch skills are discoverable. The small Codex wrappers render the
original procedures with reviewed host-specific command adaptations; a changed
source without a reviewed adaptation produces an error instead of running a
stale copy. Original user-only invocation policies remain user-only.

| Mechanism | Codex behavior |
| --- | --- |
| SessionStart | Constitution, shared context, current session identity, startup/resume/compact handling. A fork starts its own state; it never guesses a parent by newest-file time. |
| UserPromptSubmit | Live gear, sprint clock, dispatch guidance and emission budget. |
| PreToolUse | Denies matched hot git actions. Codex does not support Claude's one-keypress `ask` hook result. |
| Stop | Session breadcrumb, landed-work logging and bounded recognition/sprint feedback. It does not demand unavailable cron tools. |
| Repeat-red feedback | Available through the explicit runner below. Ordinary shell calls have no automatic repeat-red detection on the tested Codex version. |

If you decide to run a denied hot action, manually disable the specific Clutch
hook in `/hooks`, authorize/retry your intended action, then re-enable it. Clutch
never stores a permanent approval, changes native approvals, or disables a hook
on your behalf.

Codex 0.174.0's `PostToolUse` response for unified exec contains raw stdout,
without the exit metadata in the separate model-facing formatter. Output text
can imitate status headers, so Clutch does not infer success or failure from it.
This is why there is no Codex PostToolUse registration. See the
[installed-version runtime source](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/core/src/tools/context.rs)
and [native hooks reference](https://learn.chatgpt.com/docs/hooks.md).

## Runner and helpers

Use the plugin path shown by Codex's skill discovery. The wrappers resolve their
own bundle, including after the plugin has been installed into a cache:

```sh
python3 /path/to/clutch/scripts/codex.py run -- pytest tests/
python3 /path/to/clutch/scripts/codex.py helper status
python3 /path/to/clutch/scripts/codex.py helper tempo craft
python3 /path/to/clutch/scripts/codex.py helper sprint-start 'one passing check'
```

The runner executes argv directly (`shell=False`) in the current working
directory with the current environment. It preserves child stdout/stderr and
the real exit code, then feeds that outcome into Clutch's existing repeat-red
logic. A returned recognition hint is appended to stderr as model context; it
does not itself spend a user-visible emission. Signals, cancellation and spawn
failures are not green or repeated test failures. A missing/unsafe state skips
feedback without turning a failing command into success.

For cc10x heavy checks, compose `heavy_check → Clutch run → test command`:
cc10x's `tools/heavy_check.py` wraps this runner, so admission and configuration
failures stay outside repeat-red feedback while admitted tests still use it.
Follow [cc10x's test-process guidance](https://github.com/yuvalraz/cc10x/blob/branded-cc10x/plugins/cc10x/skills/agent-common/SKILL.md#test-process-discipline)
for admission and timeout mechanics. Standalone Clutch keeps the direct runner above.

Normal command completion also kills any remaining owned group members before
returning its original status or recording feedback, including success, failure
and a command that exits from a signal.

Positive exit codes 128 and above are ambiguous (shells commonly encode a
signal as 128 plus its number), so they also leave red records unchanged.
SIGINT/SIGTERM cancellation goes to the command's own process group, including
ordinary descendants of an explicit shell. After a one-second cleanup grace,
remaining group members are killed. The caller's process group is never
signaled. A macOS permission error is treated as completed cleanup only when
the process table confirms no live member remains in that owned group; live
or unverifiable groups remain errors. Commands that deliberately detach into another process group are
outside this foreground runner's cancellation contract.

Shell operators are not interpreted implicitly. When a shell expression is
actually intended and authorized, pass a shell explicitly, such as
`run -- sh -c 'pytest && make check'`. Existing expected-failure exclusions and
runner classification still apply. This helper runs in the foreground and
does not grant command permissions beyond the caller's session.

Every helper and runner resolves the current `CODEX_THREAD_ID` on invocation.
A native child uses its own thread identity, even when its prompt contains a
parent's old state path. For a deliberate headless call or fixture, pass the full
identity explicitly before the operation:

```sh
python3 /path/to/clutch/scripts/codex.py helper --session-id '<full-id>' status
python3 /path/to/clutch/scripts/codex.py run --session-id '<full-id>' -- pytest
```

Rendering with `skill <name>` is stateless and accepts no `--session-id`.
Headless callers can set `CODEX_THREAD_ID` for each rendered command, or supply
the explicit identity to individual `helper` and `run` calls as above.

Never substitute a short display tag for the full ID. Without an identity,
stateful helpers report unavailable rather than choosing a peer or Claude state.
`helper identity` reports the resolved directory and compatible worklog tag.
`helper status` is read-only and reports the budget/sprint/Stop state from that
same directory. Stateless skill rendering needs no session identity.

## Shared and private state

The idea pool under project `.clutch/`, the brain and rituals under `~/.clutch/`,
and `~/.clutch/worklog.md` stay shared. Codex's clock, tempo, sprint, recognition
budget, repeat-red records, breadcrumb and landed-work checkpoint live under
`.clutch/codex/<sha256-of-host-and-full-session-id>/`. A compact preserves them.
No Codex path falls back to Claude's `.clutch/s/<tag>/` or folder-wide state;
Codex does not seed from or prune those directories.

Worklog ownership keeps the existing eight-hex tag format for compatibility,
derived from the host-qualified full ID rather than a UUID prefix. This remains
a short identifier with a finite collision space; it is not the private state
directory key. Private state uses the full digest. Missing IDs, unsafe paths or
symlinked session entries disable session writes rather than redirecting them.

In a plain folder, declaring tempo/focus creates that session's state. Automatic
hooks stay passive until the folder has active Clutch state. The filesystem root
and home directory are not plain-folder substrates. `CLUTCH_PLAIN=off` retains
the existing opt-out. These exclusions, an inactive folder, or unsafe/unwritable
private state do not suppress the constitution, shared worklog, or startup
intent context. Shared helpers such as `helper worklog` also remain available;
they neither create private state nor choose a Claude/peer fallback.
Codex always isolates sessions even when Claude's legacy
`CLUTCH_PER_SESSION=off` or `CLUTCH_WATCH=off` switches are set.

## Host differences

- Watch, beat and ops ticks run once when requested. The plugin does not create
  recurring jobs or invent a Claude cron registry. If you choose Codex desktop
  scheduling separately, configure an actual task in that host; local scheduled
  work depends on its runtime being available. Hooks/background command output
  do not independently start a fresh Codex turn.
- Daydream, dream-spark and explicitly requested fomo passes use actual native
  delegation when available, on the session's configured model. Without it,
  the same procedure can run synchronously and is identified as such. Claude
  fork metadata and a Claude model name do not dispatch a Codex agent.
- Session-title mutation and Claude transcript parsing are disabled. Connected
  tools remain native to each host. A missing integration uses the procedure's
  failure path; installing this port copies no credentials or connector grants.

## Maintaining the port

Version 2.23.2 shares the review policy with Claude: cc10x owns its review budget
and final-revision proof when it governs the work; standalone Clutch retains its
bounded review. Watch and beat route verified findings to that workflow without
adding a remediation loop or changing their scheduling and authorization rules.

`skills/` contains the authored procedures. `codex/adaptations.json` records the
source digest and exact reviewed substitutions; unknown source changes fail
rendering. When changing a shared skill, review its adaptations, update its
digest, regenerate, and run the checks:

```sh
python3 -B scripts/codex.py generate
python3 -B scripts/codex.py generate --check
python3 -B tests/codex_test.py
```

`generate` writes only thin metadata wrappers, preserving original explicit-only
policy. It never updates the reviewed adaptations automatically. Review every
new helper/state command in shared source and retain behavioral tests for the
rendered command, not just its wording. Also run existing shell regressions for
any changed shared script. Native discovery should show 23 enabled skills and
four untrusted hooks before a person chooses to trust them.
