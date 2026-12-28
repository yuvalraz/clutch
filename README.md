# clutch

*The coupling between intention and action.*

Not a gift. Not a deficit. A different transmission.

Clutch is a Claude Code plugin. It catches the stall the moment it happens and
hands you one small move. It banks the idea that pulled you away and turns it
into fuel for later sessions. Both halves are built on the ADHD research, not
productivity folklore.

ADHD is a performance disorder, not a knowledge one. You already know the next
step. The gap opens at the point of performance, the moment you have to act.
Most productivity tools work on knowledge: a better planner, another app, one
more system to remember. Clutch works on performance, in your editor, whether or
not your attention showed up.

It gets your existing intent to the wheels.

Codex can use the same procedures and shared context through the native port.
See [Clutch in Codex](docs/codex.md) for installation, session isolation,
supported lifecycle hooks and the explicit test runner. Claude's existing
installation and behavior remain unchanged.

## How it works

Clutch is four hooks and a set of commands. The hooks fire at fixed moments in
a session, while you can still act, because the effect degrades with distance
from that moment (Barkley). What they say is recognition. Uninvited lines are
capped at two a session; the session-start question sits outside that cap.

Two layers watch where a stall shows up: your git state, and what you are saying.
When the read is clear, the catch side may step in on its own: one smallest
move, an igniter, the triage question, or a one-line bank of a tangent through
`/clutch:fomo`, which banks only and never reports back. When the shape of the
work has changed and held, it may offer one gear shift, as a single ignorable
line. When the read is unclear, nothing happens. Silence is the default state,
and it is the anti-nag law made visible. A wrong nudge costs more than a missed
one.

The catch may reach first. The spark only answers.
Apart from fomo's silent bank and a session's armed watch, divergence, the
focuses and the upkeep commands wait until you fire them.

```
 session start --> anchor.sh -------> .clutch/   session clock
 every prompt  --> heartbeat.sh       (writes nothing)
 shell command --> red-moment.sh ---> .clutch/   repeat-red record
 turn end      --> stop.sh ---------> .clutch/   breadcrumb
                           \--------> ~/.clutch/worklog.md
 on a command  --> the skill -------> .clutch/   the pool
                           \--------> ~/.clutch  the brain
```

`.clutch/` is the pool, one per repo, or per folder outside a repo once you declare a focus there. `~/.clutch` is the brain, if you keep
one. `~/.clutch/worklog.md` is the worklog, shared by every repo. The session
clock and the repeat-red record (the hook's record of a repeated red, so a
second identical failure can be told from a first) live in each session's own
`.clutch/s/<tag>/session-state`, beside its gear (`tempo`) and sprint clock
(`sprint-start`), so parallel sessions in one folder never share a gear, a
clock or a budget. A session without its own folder (no tag, started before
the upgrade, started in a plain folder not yet active, or pruned) uses the
folder-wide `.clutch/session-state`, `.clutch/tempo` and `.clutch/sprint-start`, as
before. A new session clears out other sessions' folders untouched for 7
days. `CLUTCH_PER_SESSION=off` turns per-session state off.

### When it fires

| When | What fires | What you might see | What it writes |
|------|------------|--------------------|----------------|
| Session start (startup, resume, clear, compact, fork) | `anchor.sh` | This goes to the model, which greets you with it: your thread, last landed commit, captures held, and the smallest move to resume. On a fresh session with no gear set, one question. The model also gets the constitution and the `Worklog:` block, and this session's tag. With state sync on, it first adds the worklog lines the other side pushed. | `.clutch/s/<tag>/session-state` on a fresh session, in a repo or a folder where you declared a focus |
| Every prompt | `heartbeat.sh` | Nothing, except on the first real prompt of an untitled session, which names it `<focus> · <that prompt> @<tag>` once; a named session (yours or this one) is never touched (`CLUTCH_TITLE=off` turns this off). A dispatched worker's prompt (one that opens with a dispatch marker) declares its focus instead of the question (see Five focuses). It reminds the model which command fits which stall, how many uninvited lines are left, and the sprint clock. | Usually nothing. On a dispatched worker's prompt with no gear declared, the tempo file and one `~/.clutch/intents` line (creating `.clutch/` first when needed) |
| After a shell command | `red-moment.sh` | Usually nothing. When the same runner command fails again with the tree unchanged, the model may say one line. | `.clutch/s/<tag>/session-state` |
| Turn end | `stop.sh` | The bell: `Landed: '<subject>'. Smallest next move: one commit.`, only after 25 minutes and real movement. A live sprint shows `Sprint: N min left on '<goal>'` instead. After a long run with unbanked work, one offer to bank it. When this session holds its own open waits and no watch, the session is told to arm a watch once per new wait, first instead. In an ops session with no beat, the session is told to arm one, once a day, and then a sweep. With state sync on, it also starts a push in the background. | `.clutch/breadcrumb`, and one `moved:` line in `~/.clutch/worklog.md` naming your latest commit, when the turn landed one, and `~/.clutch/watch/<tag>` or `~/.clutch/watch/<tag>.polled` when it asks the watch, and `~/.clutch/watch/<tag>.beat` when it asks the beat or the sweep |
| On a command | the skill you named | What that command does (see Commands at a glance) | Depends on the command: the pool, the brain, `~/.clutch/rituals.md`, your review conventions file, or the auto-memory directory |

### Sessions see each other

Run two sessions at once, or come back after a compaction, and each one learns
what the others did. Every session writes to one shared log,
`~/.clutch/worklog.md`, and reads it at its next start, clear, compaction or
fork, and in an ops sweep or beat. It is not live: a running session sees a peer's line
only at one of those moments.

- Landed commits log themselves: at a turn end that landed one, the turn-end
  hook appends one `moved:` line naming your latest commit and its repo.
- The model adds the rest, silently: a `moved:` line when a loop outside git
  closes, an `on:` line when it starts work a parallel session might take.
- In ops, an action you approve that awaits a reply logs a `wait:` line
  when its ask ends with "(I'll hold this as an open loop)", and so does
  `watch <thing>`. A later `moved:` line that starts with the same ref closes it.
  Open waits show first in the `Worklog:` block and age out after 5 days.
- Any session that hands off an outward step, such as a PR or an ask, logs a
  `wait:` line that starts with its session tag. At turn end, a session that
  holds such waits and no watch is told to arm a watch once per new wait, and once more after its silent check ends.
  When every wait is a PR, the watch is a silent check that the session starts in the background:
  it reads the PRs every 10 minutes from 08:00 to 21:59 and wakes the session only when one
  merged, closed, got a review or comment from someone other than you or a bot
  (a bot's review counts when it requests changes, or its text starts "Needs changes"),
  became ready to merge in a repo your `### Merge` list names (`mergeable`),
  or gh failed on one 3 reads in a row (`unreadable`).
  Each watch tick also merges the clean PRs among its waits in those repos, approved or listed `no-review`, with a merge commit.
  A silent check that ends within 10 minutes of its start, before any wake, leaves those waits unwatched until a new wait is logged; it is not asked for again.
  Otherwise the watch is `/clutch:watch @<tag>` every 30 minutes from 08:07 to 21:37,
  one `No change.` line unless one of its waits moved, gone once none is left.
  `CLUTCH_POLL=off` keeps the 10-minute watch for every kind.
  `CLUTCH_WATCH=off` turns off the ask, the session tag and per-session state.
- An ops session is told at turn end, once a day and once more after its silent check
  ends, to start the silent check in the background. It wakes the session for a beat,
  `/clutch:beat @<tag>`, at most once an hour from 08:00 to 20:59, when another session logged a move, or sooner for a PR it can merge.
  The beat reads the moves other sessions logged since the
  last beat and the waits no session's tag owns, and says `No change.` unless
  something moved.
  The beat also merges your clean PRs, approved or listed `no-review`, in a repo your `### Merge` list names for waits no live silent check reads, before its read, and its silent check wakes it for one sooner than the hour.
  When what moved sits off the day's
  focuses, it names the focus it sits beside. After the beat's ask, the session is
  told, once a day, to arm a sweep: `/clutch:ops re-sweep armed` at 08:37, 12:37 and 16:37.
  The armed sweep only reads and speaks, plus the ops view push when it is on: it keeps the session's mode, and the actions
  and posts your delegation policy pre-approves wait for a sweep you type.
  The beat and the armed sweep stop themselves once the session's ops record is gone,
  such as when the session turns to review.
  `CLUTCH_POLL=off` keeps the hourly `/clutch:beat @<tag>` from 08:07 to 20:07.
  `CLUTCH_BEAT=off` turns off both asks;
  `CLUTCH_WATCH=off` also turns off both the beat and sweep asks.
- The next session start shows them in its `Worklog:` block.
  Claims age out after 4 h and moves after 24 h.
  At most eight lines show, and a burst of moves never pushes a claim out.
- The block is context for the model, never a list for you. `/clutch:ops`
  leaves held work out of its sweep, and your explicit ask always wins over a
  claim. `/clutch:status` reports whether the worklog is writable.

### Where state lives

1. **The pool.** A local `.clutch/` folder your repo owns: captures,
   cross-references, spark logs, idea files, the session clock and the
   breadcrumb. Clutch adds it to git's ignore list.
   Outside a repo, a folder where you declared a focus owns one too; that one is in no ignore list.
   Pool writes stay repo-scoped by design.
2. **The brain.** Keep a `~/.clutch` folder and it becomes the brain,
   the second pool level every reader sweeps, across all your repos.
   No pool item enters it ambiently: one door up, the absorb verdict in
   `/clutch:fomo`. The idea a work session almost lost feeds a family-project
   spark next week.
3. **The worklog.** `~/.clutch/worklog.md`, one short line per `moved:` note,
   `on:` claim or `wait:` loop, shared by every session in every repo.
4. **The ops view** (optional). `~/.clutch/opsview.json` turns it on: the ops session's beat and sweeps push sessions, waits and sweep items to your private Ops view page through `scripts/opsview-sync.sh`, which runs `tools/ops_sync/ops_sync.py`.
   `templates/opsview.html` is the page: it reads the Linear projects you are a member of, your assigned tickets and their initiatives, and flags a project with no initiative.
   A sweep that skipped or failed to read an integration it tried keeps the last sweep record and pushes only sessions and waits; a push that fails is said once, by a sweep, never by a beat.
   An integration unavailable for a whole session loses its earlier sweep items from the page until a sweep reads it again.
   With the file absent nothing changes.
5. **State sync** (optional). A git clone at `~/.clutch/sync` turns it on: sessions on your Mac and Claude cloud sessions then share the worklog through a private repo of yours.
   With no clone there nothing changes.

The brain is a plain directory. Point it wherever you like, including inside a
git repo you sync yourself. Clutch never moves it for you.

The assistant's own auto-memory directory is a different brain, and it gets
maintenance too. `/clutch:dream` consolidates it and prunes the index, and
`/clutch:interview` asks a short batch of questions about its thin spots.

### Share it with cloud sessions

1. Create a private repo that only you can write to, and clone it on your Mac to `~/.clutch/sync`
   with a plain `git clone` (no `--filter`), using a login that never asks for a password. If
   `~/.clutch` is itself in a git repo, ignore `sync/` there.
2. Run `sh <plugin>/scripts/state-sync.sh` once. It prints one line when something is wrong.
3. In the cloud environment, add that repo beside the one you work on, install clutch, and set
   `CLUTCH_SYNC_DIR` to the absolute path of the clone. Do not set it on your Mac: the repo's
   copies of the two rule files below would replace yours.
4. If a cloud session opens a pull request for its state push, say in your project
   instructions that pushes to this repo need none.

Your Mac pushes the last 7 days of `~/.clutch/worklog.md`, plus `rituals.md` and
`review-conventions.md`, to `main` and leaves the repo's other files alone. It does so in the
background, at a session start or a turn end, at most every 10 minutes unless the log changed.
A cloud session pushes its own worklog lines to its own `claude/` branch: it is told to run
the script once at the start and after each line it adds. Its hooks try the same push in the
background. Where they have no git sign-in that does nothing, so a commit line logged at the
end of a turn waits until the script is run there again.
Nothing is force-pushed, no branch is deleted, and the clone's checked-out files never change.

Worklog lines name repos and commit subjects, and what is pushed stays in the repo's history.
Whoever can push there can add lines to your worklog and rules to your cloud sessions.

Use one Mac per repo. The Mac's copy of the two rule files wins over a cloud edit. A rule file
you delete on the Mac stays in the repo, so empty it instead. A worklog line you delete by hand
can come back for up to 7 days. Old `claude/` branches stay until you delete them.
To turn it off, move the clone away; in the cloud, unset the variable.

## Five focuses

A fresh session opens with one question, the only one of the day:
build, ideate, ops, review, or investigate? Ignoring it is also an answer, and it never asks twice.
When you declared a focus in this folder before, the question names it first (`looks like build again`), and a plain go takes it. Outside a repo the question rides each new session too. `CLUTCH_GUESS=off` turns the guess off. `CLUTCH_INVESTIGATE=off` keeps the question to the first four.
A session a coordinator started (fan-out) is not asked: on a prompt that opens with the Orca worker preamble (after Orca's own lead-in line and paste opener when present: `You are working inside Orca`, with `Your task ID is` in the preamble's first 12 lines) or with a line `clutch-focus: <focus>`, and no gear declared, the focus is declared by the dispatch (build by default, or the one a `clutch-focus` line names; any other value means build), recorded as `/clutch:intent` does (outside a clutch folder only the record and the line, never a tempo), and the worker goes straight to its task. The same text further down a prompt is not a dispatch. An Orca worker whose brief arrives after the session starts is recognised at the start instead: when its pane's `ORCA_TERMINAL_HANDLE` is the terminal of a live, unfinished worker in `orca orchestration worker-list`, the anchor declares build in place of the question (a user's own Orca pane is still asked), and a `clutch-focus` line in the worker's first prompt replaces that build once. A worker pane that launches with a bare `/clutch:intent` gets no pick list, so nothing holds the brief. `CLUTCH_FANOUT=off` turns this off.
Declaring a focus outside a repo writes the session's tempo under `.clutch` in that folder, never in your home folder, so the gear and the budget ride every turn there as in a repo; `CLUTCH_PLAIN=off` turns that off.
`/clutch:intent` takes the answer and engages the matching gear.
Typed bare, `/clutch:intent` asks the question as a pick list with the guess first, falling back to the text question where a pick list cannot run.

**Build.** A maker session in the craft gear (explore, then commit). The catch
commands are at hand: one smallest move, a sprint, an igniter, a triage, a
retrace.
It reads lean (ranged reads, no re-reads, a failing output read in full). When cc10x governs the build, its review budget and final-revision proof apply, including fix-in-place feedback. Standalone review gets one REVISE round and at most five review-agent runs, with a final review reserved. Required unresolved defects or missing final proof keep the PR blocked; only optional leftovers can become a ticket.
UI built from a prototype is matched state by state: styles measured frame first, then the hover, click, tooltip, focus and linked-control matrix.

**Ideate.** `/clutch:ideate` puts the whole session in divergent mode: it loads
the pool, engages ballmer (fast divergence with periodic convergence
checkpoints), and holds anti-convergence until you land it.

**Ops.** `/clutch:ops` puts the session in operations mode for the day that is
meetings, people, and threads rather than a repo: one sweep of the tools you
named, the situation in a few lines, then one loop closed at a time, each
outward step on a yes. Work another session holds stays out of the sweep.
An approved step that awaits a reply is held as a `wait:` loop.
`/clutch:ops tick` checks only those waits, on request, and speaks only when one moved.
It also says so in one line when the waits cannot be read. Entering ops runs
one tick pass as part of the sweep.
With a `### Delegation` policy in `~/.clutch/rituals.md`, ops sorts what it reads: L3 waits for your yes as before, L2 does a chore you listed and logs it, L1 drafts, L0 shows only what touches the critical path, and Noise stays hidden.
A production change, a direct send, a merge or a delete always waits for a yes.
Merges of your own clean PRs, approved or listed `no-review`, in a repo your `### Merge` list names are the one exception: the watch and the beat merge them (see below).
A `### Merge` entry may add `no-review`, your standing approval of your own PRs in that repo into a branch with no review rule, and `base=<branch>`, a branch it also merges into beside the default.
Take `no-review` off when anyone else gets write access; options from every line for a repo count, and a misspelled or unknown option word is read as a note and changes nothing.
An `- Auto:` line names an intake channel, such as a review-request queue: ops posts there without a yes and logs it, and an @-mention the line does not name still waits for your yes.
Non-critical drafts wait for an approval window, 11:00 and 16:30 by default, which opens on your next sweep.
A `## Critical path` in your focus file makes the first sweep of the day open with a brief.
When the tablet inbox has new pages or typed tasks, the sweep files each line once: work under `## From the tablet` in today's focus file (or in `<state dir>/tablet.md` until that file exists) and work ideas in the fomo pool, personal and unsure ones in `~/.clutch/personal.md`, and it names what arrived without counting it.

**Review.** `/clutch:review` closes one PR at a time with your written
conventions applied. When your call on a finding implies a rule, one line
offers it as a convention, written on a yes. Each post goes out on a yes.
Reading stays lean, and review rounds end the same way as in build.
A UI PR built from a prototype shows its interaction-state evidence, or that gap is a finding.

**Investigate.** `/clutch:investigate` takes one pointer, reads the evidence
without changing anything, and speaks findings each tied to its evidence; a
reply goes out on a yes, and a fix hands off to build.

`/clutch:tempo` hands you the gearbox directly: five gears, set or reported.

## You know these moments

- **You open a project cold.** It greets you with the branch, your last landed
  commit, and the one file to pick back up. The re-orientation tax is gone.
- **You say "I don't know where to start."** One smallest next move. Never a
  list.
- **You circle the same two options for three turns without editing anything.**
  It states the move that breaks the loop. Ignorable, no yes required.
- **You look up after a fast session and cannot tell what you built.**
  `/clutch:retrace` walks it back from git and the capture pool, not memory:
  what landed, what is in flight, what pulled at you, and one move to regain
  control.
- **An idea yanks you sideways mid-task.** `/clutch:fomo` banks it in one
  line and you are back, nothing lost, while a background pass reads it.
  A sprint's deflected ideas bank through the same door.
  When you sit down to explore, the banked lines are the anchors,
  and a retrace hands back the ones from its window.

It never counts days, never mentions a streak, never shames. The anti-nag stance
is a mechanism. A nag lays a brick that raises tomorrow's wall
(Mahan, the Wall of Awful), and streak-shaming apps manufacture the failure they
claim to fix. Clutch fires on zero movement, never on slowness.
Slow is legal. You are allowed to think.

## Commands at a glance

Twenty-three commands, same heartbeat, opposite directions. The catch side meets you
when work stops moving. The spark side banks what pulls you and hands it back
as ignition. The rest set the session's focus, run the day, and check on clutch.

| Command | What it does | Use it when |
|---------|--------------|-------------|
| **Catch** | | |
| `/clutch:smallest-move` | Names one move you can finish in one sitting, as an ignorable line | You cannot see where to start |
| `/clutch:sprint` | A fixed 20 minutes on one minimal shippable; deflected ideas bank | You want a timebox |
| `/clutch:ignite` | Recasts work you already understand as a speed-run | You dread the boring plumbing |
| `/clutch:triage` | Asks the one question that separates a wall from forgetting | A task did not happen and you do not know why |
| `/clutch:retrace` | Rebuilds a blurred session from git and the pool | You lost track of what you built |
| **Spark** | | |
| `/clutch:fomo` | Banks a link or a thought in one line; a background pass reads it and returns absorb, park, or release | A tab you cannot close, or an idea mid-task |
| `/clutch:spark` | A chain reaction: one anchor, ping-pong hops, a trace-back at the end | You sit down to explore |
| `/clutch:daydream` | Runs a few associative hops in the background and banks them | A connection whispers while you work |
| `/clutch:dream-spark` | Cross-references everything the pool holds | You want what connects that nobody is watching |
| **Focus and day** | | |
| `/clutch:intent` | Declares the session's focus and engages the gear | The session-start question, or a change of plan |
| `/clutch:ideate` | Divergent mode for the whole session | An ideate session |
| `/clutch:ops` | Operations mode: one sweep, one loop at a time | A day of meetings, people, and threads |
| `/clutch:watch` | One tick of a session's armed watch: reads only that session's waits, `No change.` unless one moved | Sent by a session's armed watch, or run on its silent check's wake; you rarely type it |
| `/clutch:beat` | One beat of an ops session: what other sessions moved and the waits no session's tag owns, `No change.` unless something moved | Sent by an ops session's beat, or run on its silent check's wake; you rarely type it |
| `/clutch:review` | Review mode: one PR at a time, your conventions applied | A review session |
| `/clutch:investigate` | Investigate mode: one pointer read to findings, each tied to its evidence | A DM, thread, PR, error or claim to check |
| `/clutch:tempo` | Sets or reports the gear: espresso, craft, ballmer, freefall, ferment | You want the gearbox itself |
| `/clutch:morning` | Opens the day: focus check, deep ping, one divergent beat, one quick win, the first move | The start of your day |
| `/clutch:eod` | Closes the day: a mini-retro without shame, tomorrow's focuses, one fun slot | The end of your day |
| `/clutch:rituals` | Asks for your day's facts once and writes `~/.clutch/rituals.md` | Before the first morning, or when your days change |
| **Upkeep** | | |
| `/clutch:status` | Reports whether the hooks are alive in this repo and session | Right after install, or when the bell seems silent |
| `/clutch:dream` | Consolidates the auto-memory brain and prunes its index | That brain has grown long or stale |
| `/clutch:interview` | Asks one batch of questions about that brain's thin spots | You want the gaps filled |

Ignite is not spark. Ignite recasts dread as a challenge; spark runs divergence.

The day anchors fire when you fire them, at whatever anchor time your
`~/.clutch/rituals.md` names. Run `/clutch:rituals` again any time to change it.

## The research

The wording carries seven digested sources of ADHD research: Barkley, Brown,
Dodson, Mahan, Hallowell. Each has a hand-assigned weight and an annotated place
in the argument. Nothing reads the corpus at runtime. The judgment is baked into
fixed wording and constants.

- [GLOSSARY.md](GLOSSARY.md): every private term this repo leans on, defined and
  attributed.
- [ANNOTATIONS.md](ANNOTATIONS.md): the editorial layer. What to trust, what is
  quarantined, how the claims connect.

The quarantine list is the part most tools skip. Ego depletion, the idea that
willpower is a fuel tank you refill with glucose and breaks, is in the canon and
kept out of the product. It is a replication-crisis casualty, and a fuel model
inside a performance frame contradicts both Barkley and this tool.

The seven that cleared the bar, plus the one dropped and why:

| Source | Resonance | Status |
|--------|-----------|--------|
| Barkley, *30 Essential Ideas You Should Know about ADHD* (27-part lecture, one digest) | high | done |
| Thomas E. Brown, *Emotions and Motivation in ADHD* (CHADD lecture) | high | done |
| Hallowell & Ratey, *ADHD 2.0* webinar | med | done |
| Barkley, *ADHD and the Nature of Self-Control* (1997 book) | n/a | dropped: no e-book edition exists; its model matured into *Executive Functions* (2012), already digested |
| Barkley, *Executive Functions* (2012 book, Guilford DRM-free ePub) | high | done |
| Thomas E. Brown, *Smart but Stuck* (Burnett Seminar lecture, 2014: the high-IQ coast-to-collapse pattern) | high | done: the lecture stands in for the book, which has no DRM-free edition |
| Dodson, *Defining Features of ADHD* (ADDitude lecture: interest-based nervous system, RSD, hyperarousal) | high | done |
| Mahan, *the Wall of Awful* (StudyPro "Unlocking ADHD" webinar) | high | done |

**Why the library looks empty.** `sources/` carries no text on GitHub. The
transcripts and book texts are third-party copyrighted material and stay local
by design. What is public is the editorial layer and the harness built on it.

## Safe on a work repo

Clutch runs in any Claude Code session: a side project, a family project, or a
work repo.

It carries nothing personal. It reads your git state, its own `.clutch/` folder,
your `~/.clutch` brain if you keep one, and the conversation in front of it.
Some commands read more, and only when you fire them or a session's armed
watch or beat fires one: `/clutch:dream` and
`/clutch:interview` read the assistant's auto-memory directory,
`/clutch:review` reads your conventions file and the PR in front of it, and
`/clutch:investigate` reads the pointer you give it and what that pointer names.
`/clutch:morning`, `/clutch:eod`, `/clutch:ops` and `/clutch:review` read
`~/.clutch/rituals.md` for your day's facts, integrations and conventions path.
Morning and eod also read the state dir it names and your focus files.
Ops also reads the tablet inbox under `~/.clutch/inbox/`, and `~/.clutch/people.md` when it exists, to sort what arrived.
`/clutch:watch` reads the waits its session tag owns in `~/.clutch/worklog.md`,
and the PRs, threads and other items they name.
`/clutch:beat` reads `~/.clutch/worklog.md` and the items its waits name.
Their merge pass, `scripts/merge.sh`, also reads the `### Merge` list in `~/.clutch/rituals.md`.
With the ops view on (`~/.clutch/opsview.json` exists), the ops session's beat and sweeps also read that file, and `~/.clutch/people.md` to keep its lines out of what they send.
With state sync on, the hooks also read your clone of the state repo.

One thing to know before you mix contexts: a brain entry banked at home surfaces in
whatever repo you run these skills in, a work repo included. Whether that is
fine is your call.

It writes the local `.clutch/` folder, plus your brain on an absorb verdict, and,
in a repo, adds the local folder to git's ignore list. Sessions also append one-line notes
of what moved to `~/.clutch/worklog.md`, so parallel sessions can see each
other. That log is not pool stock: it and the watch markers
`~/.clutch/watch/<tag>`, `<tag>.beat`, `<tag>.poll`, `<tag>.woke`, `<tag>.polled` and `merge.failed` are the only things sessions write to `~/.clutch`
without a command or a verdict. The log is global: its lines,
commit subjects and repo names included, reach sessions in every repo, a work
repo included. If you keep no `~/.clutch` yet, the first note creates it, and
that folder is the brain: from then on an absorb verdict in `/clutch:fomo`
files ideas into `~/.clutch/ideas/`, which sessions in every repo read,
instead of the repo's `.clutch/ideas/`.
With the ops view on, the ops session's beat and sweeps also write `~/.clutch/opsview/` and `~/.clutch/sweep.json` without a command, and send what changed to your private Ops view page; a write cut short can leave `~/.clutch/.sweep.json.tmp` or a dot-named `.tmp` file under `~/.clutch/opsview/`, which the next run overwrites.
With state sync on, the hooks also add the other side's lines to `~/.clutch/worklog.md`, write inside the clone's `.git` and push to your state repo; in a cloud session they also write `rituals.md` and `review-conventions.md` in `~/.clutch`.

Every other write comes from a command you fire. `/clutch:fomo --brain` banks
straight to the brain. `/clutch:rituals` writes `~/.clutch/rituals.md`.
`/clutch:intent` appends the folder and focus to `~/.clutch/intents` when `~/.clutch` exists.
`/clutch:review` appends a convention to your conventions file on a yes.
`/clutch:dream` and `/clutch:interview` write the auto-memory directory.
`/clutch:morning` writes today's focus file when it is missing and moves tablet
lines waiting in `<state dir>/tablet.md` into it, and
`/clutch:eod` writes tomorrow's, in the state dir your `~/.clutch/rituals.md`
names, which can sit outside both `.clutch/` and `~/.clutch`.
When a key they
need is unset, morning, eod, ops and review ask for it, and most of the time
offer to save a missing key into `~/.clutch/rituals.md`, on a yes.
When the tablet inbox has new pages or typed tasks, `/clutch:ops` files them: work lines into today's focus file (or, with no focus file set, `~/.clutch/personal.md`), work ideas into `~/.clutch/captures.md`, the rest into `~/.clutch/personal.md`, which it creates; it keeps a ledger of what it filed under `~/.clutch` and deletes each capture once filed; before today's focus file exists, work lines wait in `<state dir>/tablet.md` and move into that file once it does.

Some commands reach out, and only when you invoke them or a session's armed
watch or beat fires one. `/clutch:fomo` fetches
a banked link, and a spark, daydream, dream-spark, or ideate pass may run a web
search. `/clutch:ops` and `/clutch:morning` check the integrations you named, and with the ops view on `/clutch:ops` also pushes to your Ops view page.
`/clutch:morning` and `/clutch:eod` run the prep command you set, and the
extra and close-out steps you wrote can use your integrations.
`/clutch:review` reads PRs and posts to one only on a yes.
`/clutch:investigate` reads what the pointer names and sends a reply only on a yes.
`/clutch:watch` checks the integrations its session's waits name, every 30
minutes (every 10 with `CLUTCH_POLL=off`) or on its silent check's wake, until none is left.
`scripts/poll.sh`, the silent check a session starts in the background while it holds PR waits or is an ops session, calls `gh`, and `scripts/merge.sh --ready` for a PR in a repo your `### Merge` list names, and nothing else.
`scripts/merge.sh`, the merge pass the watch and the beat run, calls `gh` and nothing else, and merges only PRs in the repos your `### Merge` list names.
`/clutch:beat` checks the integrations its waits name, at most once an hour when another session logged a move, or sooner for a PR it can merge, on its silent check's wake (every hour with `CLUTCH_POLL=off`), while an ops session is open, and with the ops view on it sends what changed to your Ops view page in one `ArtifactData` batch, plus one retry when a document is refused.
An ops session's armed sweep sends `/clutch:ops re-sweep armed` at 08:37, 12:37 and 16:37, and only reads, plus the ops view push when it is on, until the session's ops record is gone.
With state sync on, `scripts/state-sync.sh` runs `git fetch` and `git push` on the clone you made.
Apart from that no hook script here touches the network, and you
can verify it:

```
grep -rE 'curl|wget|/dev/tcp|nc ' scripts/
```

That returns nothing.
The one Python helper in `scripts/` sends nothing either: its test suite parses its imports and fails on any network module.
`tools/ops_sync/ops_sync.py` sends nothing either: it writes local files, and its test suite fails on any network import; the model makes the one `ArtifactData` batch, plus one retry when a document is refused.

It is read-mostly and fails open, so it sits underneath whatever else you run.
On a repo with stricter guardrails, the strictest rule wins. It
composes. It does not fight.

## Install

Two commands. Zero configuration.

```
/plugin marketplace add yuvalraz/clutch
/plugin install clutch@clutch
```

No settings, no env vars. The opinions are the product.

One optional allow rule: a session that holds PR waits, or an ops session,
starts its silent check with the shell, which asks permission each time. Add
`Bash(sh */clutch/*/scripts/poll.sh*)` to `permissions.allow` in your Claude
Code settings to skip that ask. From a local checkout, allow
`Bash(sh <checkout>/scripts/poll.sh*)` instead.
`Bash(sh */clutch/*/scripts/merge.sh*)` lets merges run without the shell's ask; leave it out and each merge pass asks you first.
With the ops view on, the beat and sweeps also run `scripts/opsview-sync.sh`: allow `Bash(sh */clutch/*/scripts/opsview-sync.sh*)`, or `Bash(sh <checkout>/scripts/opsview-sync.sh*)` from a checkout, the same way.
In a cloud session with state sync, allow `Bash(sh */clutch/*/scripts/state-sync.sh*)` the same way.

One exception, and it is deliberate: one optional file holds your day's facts
and tool names. The core carries opinions; your day carries facts: which days
you work, where your focuses live, what to read first, which integrations ops
checks, where your review conventions live. `/clutch:rituals` asks for them
once and writes `~/.clutch/rituals.md`. Most commands that find a key missing
ask for that one value and offer to save it; say no, and they may ask again.

## Who it's for

The smart-but-stuck profile Brown calls coast-to-collapse. Intelligence masks
the deficit until the wall, and makes the crash more shame-laden, because
"you're so smart" was the standing explanation the whole way down. If launching
is easy and finishing is where your projects die, it is aimed at you.

## How it was built

One source, one clean file, one commit, in public. Never "ingest everything,
ship when done." If the tool meant to help me finish things could not finish
itself, it would not work. This repo was its first test. Plain markdown, one
file per source, hand-assigned resonance weight, no vector DB.

<!-- ponytail: markdown corpus; add embeddings (sqlite-vec) only when grep+read
     measurably falls short, i.e. when the corpus outgrows a context window. -->

**Is this abandoned?** Finished is a deliberate state for an opinionated tool.
No news is stability. The version bumps for exactly three reasons: new research
clears the bar, wording fails in the wild, or the plugin API drifts.

**Some things stay manual on purpose.** When a task did not happen, it asks
whether you flinched or forgot, because guessing wrong there does harm. It will
not pretend to read your mind. Fomo never surfaces on its own.

**It is tested two ways.** `tests/` pins the wording and the hook behavior in
plain sh. `evals/` checks the routing itself: each case runs once with clutch
and once without, and the score is the difference. A stall that gets one move
with clutch and a numbered plan without it is the whole point, measured.
`claude plugin eval .` runs it.

Built in public, with AI assistance. It runs in my own development sessions, so
if it breaks, I am the first it bites. That is the warranty.

## Changes

### 2.24.0

Sessions on your Mac and Claude cloud sessions can share one worklog, through a
private git repo of yours. It is off until you clone that repo to `~/.clutch/sync`;
see Share it with cloud sessions.

### 2.23.4

A dispatched Orca worker starts without the focus pick list. The anchor also
recognises Orca's structured workers (`structworker_` handles), and a worker pane
that launches with a bare `/clutch:intent` keeps the declared build instead of
opening the list and holding the brief until someone answers.

### 2.23.3

The hot-pause hook is removed on Claude and Codex. Claude Code's own permission
rules gate force-push, `reset --hard` and the rest.

### 2.23.2

Review and build follow the owning workflow's budget and final-revision proof.
Watch and beat hand verified external findings back to that workflow, including
fix-in-place feedback. Standalone review keeps a bounded stop and cannot call
substantive unreviewed changes reviewed. Claude and Codex packages share this policy.
Codex documents cc10x admission outside the Clutch test runner and preserves
cancellation status after verified zombie-only process-group cleanup on macOS.
The runner also cleans ordinary background descendants after success, failure
or a child signal, before returning the command's status.
