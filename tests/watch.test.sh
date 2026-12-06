#!/bin/sh
# Armed watch: the session tag and the owned wait loops. T1-T5 and T4b cover
# clutch_session_tag (the first "session_id" key of the hook input JSON, cut
# to 8 chars of [0-9A-Za-z-], rc 1 with no stdout otherwise). O1-O5 cover
# clutch_owned_loops (the open wait lines whose field 6 equals the tag; rc 1
# with no worklog, rc 2 on an unreadable worklog, a worklog path that cannot
# be stat'ed, an empty HOME or a malformed tag; a wait re-held after a moved:
# line on the same ref is open again). O6-O8 cover two sessions waiting on
# one ref (a tagged moved: closes only its tag, an untagged one closes both);
# O9 a failing tail is rc 2, never an empty read; O10 an @handle in untagged text stays plain text. A1-A5 cover the anchor's
# "Session tag: @<tag8>" line (dropped without a session_id or under
# CLUTCH_WATCH=off); K1-K4 pin the constitution's wait: verb, the watch
# tick carve-out, the untagged wait and the one-token baseline. S1-S19,
# S2b, S2c and S10b cover the stop.sh watch gate (one block line while the
# session holds an owned open wait not yet recorded in ~/.clutch/watch/<tag8>
# and no "prompt" whose whole value is /clutch:watch @<tag8>; S19 bounds the
# time on a ~160 KB message), all under CLUTCH_POLL=off, the 2.16.2 asks.
# P1-P16 with P3b-P3l, P6b-P6e and P10b cover the silent-check gate with
# CLUTCH_POLL unset (WPOLL, WCRON30, the stale .poll restart, the path rule,
# the 2.16.2 record read on upgrade and 75ddf0e's ask after a revert); PZ
# proves the off mode matches 75ddf0e byte for byte, files included.
# prelude.sh, anchor.sh, stop.sh and the constitution are staged into a
# scratch tree and run from a scratch repo or a non-git dir under a scratch
# HOME. PRELUDE_SH, ANCHOR_SH, STOP_SH and CONST_FILE override the targets
# for replay against a historical version. Silent on pass apart from PASS.
set -u
unset CLUTCH_WATCH CLUTCH_POLL CLUTCH_POLL_SLEEP CLUTCH_INVESTIGATE CLAUDE_PLUGIN_ROOT ORCA_TERMINAL_HANDLE

HERE=$(cd "$(dirname "$0")" && pwd)
P=${PRELUDE_SH:-$HERE/../scripts/prelude.sh}
A=${ANCHOR_SH:-$HERE/../scripts/anchor.sh}
K=${CONST_FILE:-$HERE/../rules/constitution.md}
S=${STOP_SH:-$HERE/../scripts/stop.sh}
PL=${POLL_SH:-$HERE/../scripts/poll.sh}
for f in "$P" "$A" "$K" "$S" "$PL"; do
  [ -f "$f" ] || { echo "FAIL: missing $f"; exit 1; }
done

T=$(mktemp -d) || exit 1
trap 'chmod -R u+rwx "$T" 2>/dev/null; rm -rf "$T"' EXIT
HOME=$T/home
export HOME
mkdir -p "$HOME" "$T/scripts" "$T/plain" "$T/rules"
cp "$P" "$T/scripts/prelude.sh"
cp "$A" "$T/scripts/anchor.sh"
cp "$S" "$T/scripts/stop.sh"
cp "$PL" "$T/scripts/poll.sh"
cp "$K" "$T/rules/constitution.md"
W="$HOME/.clutch/worklog.md"
NOW=$(date +%s)
fail=0

# tag <json>: clutch_session_tag on json; sets OUT and RC.
OUT=""
RC=0
tag() {
  OUT=$(cd "$T/plain" && . "$T/scripts/prelude.sh" && clutch_session_tag "$1" 2>/dev/null); RC=$?
}
# owned <arg>: clutch_owned_loops on arg; sets OUT, RC and ERR (stderr).
ERR=""
owned() {
  OUT=$(cd "$T/plain" && . "$T/scripts/prelude.sh" && clutch_owned_loops "$1" 2>"$T/err"); RC=$?
  ERR=$(cat "$T/err")
}
# is <label> <rc> <stdout>: exact rc and stdout.
is() {
  [ "$RC" = "$2" ] && [ "$OUT" = "$3" ] \
    || { echo "FAIL: $1 -- rc $RC stdout [$OUT], want rc $2 stdout [$3]"; fail=1; }
}
# seed: an empty worklog; add <age> <rest>: append one line aged <age> s.
seed() { rm -rf "$HOME/.clutch"; mkdir -p "$HOME/.clutch" && : > "$W"; }
add() { printf '%s %s\n' "$((NOW - $1))" "$2" >> "$W"; }

ID='0123abcd-4567-89ab-cdef-0123456789ab'
tag "{\"session_id\":\"$ID\",\"source\":\"startup\"}"
is T1 0 '@0123abcd'
tag '{"source":"startup"}'
is T2 1 ''
tag '{"session_id":"ab/cd","source":"startup"}'
is "T3 slash" 1 ''
tag '{"session_id":"ab\"c","source":"startup"}'
is "T3 escaped quote" 1 ''
tag "{\"session_id\":\"$ID\",\"last_assistant_message\":\"x \\\"session_id\\\":\\\"ffffffff\\\" y\"}"
is T4 0 '@0123abcd'
tag "{\"session_id\":\"$ID\",\"nested\":{\"session_id\":\"ffffffff\"}}"
is T4b 0 '@0123abcd'
tag '{"session_id":"abc123"}'
is T5 0 '@abc123'

# O1/O4: only the open line whose field 6 is the tag, raw with its epoch.
seed
add 500 'proj wait: gh:o/r#1 b1 @0123abcd mine open'
add 400 'proj wait: gh:o/r#2 b1 untagged wait'
add 300 'proj wait: gh:o/r#3 b1 @ffffffff someone else'
add 200 'proj wait: gh:o/r#4 b1 @0123abcd mine but moved'
add 100 'proj moved: gh:o/r#4 merged'
add 50 'proj wait: gh:o/r#5 b1 note @0123abcd tag as 7th token'
owned '@0123abcd'
is O1 0 "$((NOW - 500)) proj wait: gh:o/r#1 b1 @0123abcd mine open"
owned '@nobody'
is "O4 no match" 0 ''

# O2: no worklog is rc 1 with empty stderr; a directory, or a worklog that
# cannot be stat'ed (no-x parent, dangling symlink, parent is a file, empty
# HOME), is rc 2, never "no worklog".
rm -rf "$HOME/.clutch"
owned '@0123abcd'
is "O2 none" 1 ''
[ -z "$ERR" ] || { echo "FAIL: O2 none -- stderr [$ERR], want empty"; fail=1; }
mkdir -p "$W"
owned '@0123abcd'
is "O2 dir" 2 ''
seed
chmod a-x "$HOME/.clutch"
owned '@0123abcd'
is "O2 no-x parent" 2 ''
chmod u+x "$HOME/.clutch"
rm -f "$W" && ln -s "$T/nowhere" "$W"
owned '@0123abcd'
is "O2 dangling symlink" 2 ''
rm -rf "$HOME/.clutch" && : > "$HOME/.clutch"
owned '@0123abcd'
is "O2 parent is a file" 2 ''
rm -f "$HOME/.clutch"
HOME=''
owned '@0123abcd'
HOME=$T/home
is "O2 empty HOME" 2 ''

# O3: a malformed tag is rc 2, never "no owned waits".
seed
add 100 'proj wait: gh:o/r#1 b1 @0123abcd mine'
for bad in '0123abcd' '' '@' '@a/b'; do
  owned "$bad"
  is "O3 [$bad]" 2 ''
done
# Non-ASCII letters under a UTF-8 locale, where a range class matches them.
LC_ALL=en_US.UTF-8
export LC_ALL
for bad in '@é' '@abü'; do
  owned "$bad"
  is "O3 [$bad]" 2 ''
done
unset LC_ALL

# O5: wait, moved, then the re-held wait on the same ref: only the re-held line.
seed
add 300 'proj wait: gh:o/r#1 b1 @0123abcd pr one'
add 200 'proj moved: gh:o/r#1 approved'
add 100 'proj wait: gh:o/r#1 b2 @0123abcd pr one re-held'
owned '@0123abcd'
is O5 0 "$((NOW - 100)) proj wait: gh:o/r#1 b2 @0123abcd pr one re-held"

# O6-O8: two sessions wait on the same ref. Each tag reads its own line; a
# moved: line tagged @A closes only @A's wait; an untagged moved: closes both.
two() {
  seed
  add 300 'proj wait: gh:o/r#1 b1 @0123abcd mine'
  add 200 'proj wait: gh:o/r#1 b1 @ffffffff peer'
}
two
owned '@0123abcd'
is "O6 mine" 0 "$((NOW - 300)) proj wait: gh:o/r#1 b1 @0123abcd mine"
owned '@ffffffff'
is "O6 peer" 0 "$((NOW - 200)) proj wait: gh:o/r#1 b1 @ffffffff peer"
add 100 'proj moved: gh:o/r#1 @ffffffff approved'
owned '@0123abcd'
is "O7 mine kept" 0 "$((NOW - 300)) proj wait: gh:o/r#1 b1 @0123abcd mine"
owned '@ffffffff'
is "O7 peer closed" 0 ''
two
add 100 'proj moved: gh:o/r#1 merged'
owned '@0123abcd'
is "O8 mine closed" 0 ''
owned '@ffffffff'
is "O8 peer closed" 0 ''

# O9: tail failing after the -f/-r guard is rc 2 (unreadable), never an empty
# read the watch would take for "no wait left".
seed
add 100 'proj wait: gh:o/r#1 b1 @0123abcd mine'
mkdir -p "$T/shim"
printf '#!/bin/sh\nexit 1\n' > "$T/shim/tail"
chmod +x "$T/shim/tail"
OPATH=$PATH
PATH=$T/shim:$PATH
owned '@0123abcd'
PATH=$OPATH
is "O9 owned" 2 ''
OUT=$(cd "$T/plain" && PATH=$T/shim:$PATH && . "$T/scripts/prelude.sh" && clutch_open_loops 2>/dev/null); RC=$?
is "O9 open loops" 2 ''

# O10: an @handle in untagged text is plain text, as before tags existed. Only
# @ plus 8 lowercase hex is a session tag.
loops() { OUT=$(cd "$T/plain" && . "$T/scripts/prelude.sh" && clutch_open_loops 2>/dev/null); RC=$?; }
seed
add 200 "proj wait: gh:o/r#1 base Or's review"
add 100 'proj moved: gh:o/r#1 @or approved'
loops
is "O10 handle moved closes" 0 ''
seed
add 200 'proj wait: slack:C1/1.2 1.2 @dan please answer'
add 100 'proj moved: slack:C1/1.2 @eve replied'
loops
is "O10 handle wait closes" 0 ''
seed
add 200 'proj wait: slack:C1/1.2 1.2 @danielle first ask'
add 100 'proj wait: slack:C1/1.2 1.3 second ask'
loops
is "O10 later wait replaces" 0 "$((NOW - 100)) proj wait: slack:C1/1.2 1.3 second ask"

# --- Anchor tag line. anc <dir> <json>: the staged anchor run from dir on
# json, with CLUTCH_WATCH set to $WATCH; sets OUT and RC. fix: a fresh repo
# .clutch (breadcrumb only) and a one-line worklog, so each run starts alike.
R=$T/repo
mkdir -p "$R"
git -C "$R" init -q
WATCH=''
anc() {
  OUT=$(cd "$1" && printf '%s' "$2" | CLUTCH_WATCH=$WATCH GIT_CEILING_DIRECTORIES=$T sh "$T/scripts/anchor.sh" 2>/dev/null); RC=$?
}
fix() {
  rm -rf "$R/.clutch" && mkdir -p "$R/.clutch"
  printf 'b; most recent: notes.md\n' > "$R/.clutch/breadcrumb"
  seed
  add 100 'proj moved: gh:o/r#9 merged'
}
# tagged <label>: rc 0 and exactly one Session tag line, @0123abcd.
tagged() {
  [ "$RC" = 0 ] && [ "$(printf '%s\n' "$OUT" | grep -c '^Session tag:')" = 1 ] \
    && printf '%s\n' "$OUT" | grep -qx 'Session tag: @0123abcd' \
    || { echo "FAIL: $1 -- rc $RC, want one 'Session tag: @0123abcd' line in [$OUT]"; fail=1; }
}
# untagged <label>: rc 0 and no Session tag line.
untagged() {
  [ "$RC" = 0 ] && ! printf '%s\n' "$OUT" | grep -q 'Session tag:' \
    || { echo "FAIL: $1 -- rc $RC, want no Session tag line in [$OUT]"; fail=1; }
}
ASKLINE='Intent for this session: build, ideate, ops, review, or investigate? /clutch:intent sets the frame.'

# A1: startup in a repo: one tag line, the intent ask still last.
fix
anc "$R" "{\"session_id\":\"$ID\",\"source\":\"startup\"}"
tagged A1
[ "$(printf '%s\n' "$OUT" | tail -n 1)" = "$ASKLINE" ] \
  || { echo "FAIL: A1 -- intent ask is not the last line in [$OUT]"; fail=1; }

# A2: every other source carries the tag too.
for src in resume compact clear fork; do
  fix
  anc "$R" "{\"session_id\":\"$ID\",\"source\":\"$src\"}"
  tagged "A2 $src"
done

# A3: outside git, without and with a worklog; after the Worklog block.
rm -rf "$HOME/.clutch"
anc "$T/plain" "{\"session_id\":\"$ID\",\"source\":\"startup\"}"
tagged "A3 no worklog"
fix
anc "$T/plain" "{\"session_id\":\"$ID\",\"source\":\"startup\"}"
tagged "A3 worklog"
printf '%s\n' "$OUT" | awk '/^Worklog:$/ { w = NR } /^Session tag: / { s = NR } END { exit !(w && s > w) }' \
  || { echo "FAIL: A3 -- tag line not after the Worklog block in [$OUT]"; fail=1; }

# A4: no session_id, or bad JSON: no tag line, rc 0.
for j in '{"source":"startup"}' '{"session_id":' 'not json' '{"session_id":"ab/cd","source":"startup"}'; do
  fix
  anc "$R" "$j"
  untagged "A4 [$j]"
  [ "$j" != '{"source":"startup"}' ] || [ "$(printf '%s\n' "$OUT" | tail -n 1)" = "$ASKLINE" ] \
    || { echo "FAIL: A4 [$j] -- intent ask is not the last line in [$OUT]"; fail=1; }
done

# A5: CLUTCH_WATCH=off with a session_id prints what the same anchor prints
# for the input without one, in a repo and outside git.
for d in "$R" "$T/plain"; do
  fix
  anc "$d" '{"source":"startup"}'
  BASE_OUT=$OUT
  fix
  WATCH=off
  anc "$d" "{\"session_id\":\"$ID\",\"source\":\"startup\"}"
  WATCH=''
  untagged "A5 off [$d]"
  [ "$OUT" = "$BASE_OUT" ] \
    || { echo "FAIL: A5 [$d] -- off output differs from no-session_id output: [$OUT] vs [$BASE_OUT]"; fail=1; }
done

# --- K1-K4: constitution pins, whitespace joined so wrapped prose matches.
J=$(tr -s '[:space:]' ' ' < "$T/rules/constitution.md")
kpin() {
  case "$J" in *"$2"*) ;; *) echo "FAIL: $1 -- constitution lacks: $2"; fail=1 ;; esac
}
kpin "K1 wait verb" "wait: when an outward action leaves you waiting on someone else's move"
kpin "K1 wait text" '<kind>:<ref> <baseline> <session tag> <what you wait for>'
kpin "K2 watch tick invited" "A tick from the session's armed watch, beat or sweep is invited output too."
kpin "K3 untagged wait" "No Session tag line: omit the tag, never a peer's."
kpin "K4 one-token baseline" "The baseline is one token: hyphens, no spaces."

# --- S1-S14, S2b: the stop.sh watch gate. stp <dir> <json>: the staged
# stop.sh run from dir on json, with CLUTCH_WATCH set to $WATCH; sets OUT and
# RC. fresh <fixture>: a fresh copy at $T/run, because stop.sh writes the
# breadcrumb and state. Scratch repos carry a repo-local identity only.
unset XDG_CONFIG_HOME
GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_NOSYSTEM
# The S series keeps the 2.16.2 asks: CLUTCH_POLL=$POLL, off until the P series.
POLL=off
stp() {
  OUT=$(cd "$1" && printf '%s' "$2" | CLUTCH_WATCH=$WATCH CLUTCH_POLL=$POLL GIT_CEILING_DIRECTORIES=$T sh "$T/scripts/stop.sh" 2>/dev/null); RC=$?
}
fresh() { rm -rf "$T/run" && cp -R "$1" "$T/run"; }
mkrepo() {
  mkdir -p "$1" && git -C "$1" init -q &&
    git -C "$1" config user.email s@s && git -C "$1" config user.name s &&
    git -C "$1" commit -q --allow-empty -m "seed"
}
SF=$T/sfix
mkrepo "$SF" || exit 1
# Bell-ready: first stop 2000 s ago, base one authored commit behind HEAD.
BF=$T/bfix
mkrepo "$BF" || exit 1
mkdir -p "$BF/.clutch"
printf 'stop %s\nbase %s\n' "$((NOW - 2000))" "$(git -C "$BF" rev-parse HEAD)" > "$BF/.clutch/session-state"
git -C "$BF" commit -q --allow-empty -m "feat bell"

BLOCK='{"decision":"block","reason":"This session holds open wait loops and no watch. Arm one now with CronCreate, schedule `*/10 8-21 * * *`, recurring, prompt `/clutch:watch @0123abcd`, then end the turn. If the user said not to watch them, just end the turn."}'
IN="{\"session_id\":\"$ID\",\"stop_hook_active\":false,\"session_crons\":[]}"
FP="$HOME/.clutch/watch/0123abcd"
# blocked <label>: rc 0 and stdout exactly the block line.
blocked() {
  [ "$RC" = 0 ] && [ "$OUT" = "$BLOCK" ] \
    || { echo "FAIL: $1 -- rc $RC stdout [$OUT], want rc 0 and the block line"; fail=1; }
}
# quiet <label>: rc 0 and no stdout.
quiet() { is "$1" 0 ''; }
# owned1: a fresh worklog holding one owned open wait.
owned1() { seed; add 100 'proj wait: gh:o/r#1 b1 @0123abcd pr one'; }
# The armed fixtures keep the pre-2.16.0 */15 schedule on purpose: a live
# session's older watch is matched by its prompt and never asked again.
crons() {
  printf '{"session_id":"%s","stop_hook_active":false,"session_crons":[{"id":"c1","cron":"*/15 8-21 * * *","prompt":"%s","recurring":true}]}' "$ID" "$1"
}

# S1: owned open wait, no watch: one valid JSON block line; the owned line
# recorded.
owned1
fresh "$SF"
stp "$T/run" "$IN"
blocked S1
if [ -x /usr/bin/python3 ]; then
  printf '%s' "$OUT" | /usr/bin/python3 -I -c 'import json,sys; d=json.load(sys.stdin); assert d["decision"] == "block"; assert "*/10 8-21 * * *" in d["reason"]; assert "/clutch:watch @0123abcd" in d["reason"]' 2>/dev/null \
    || { echo "FAIL: S1 -- block line is not the JSON block object"; fail=1; }
fi
grep -qx "$((NOW - 100)) proj wait: gh:o/r#1 b1 @0123abcd pr one" "$FP" 2>/dev/null \
  || { echo "FAIL: S1 -- owned line not recorded at $FP"; fail=1; }

# S5: a second stop on the same owned set stays quiet.
stp "$T/run" "$IN"
quiet S5
# S6: a new owned wait blocks again.
add 50 'proj wait: gh:o/r#2 b1 @0123abcd pr two'
stp "$T/run" "$IN"
blocked S6

# S2: an armed watch: no block, breadcrumb still written.
owned1
fresh "$SF"
stp "$T/run" "$(crons '/clutch:watch @0123abcd')"
quiet S2
[ -s "$T/run/.clutch/breadcrumb" ] || { echo "FAIL: S2 -- no breadcrumb"; fail=1; }

# S2b: a longer tag or another session's watch is not this session's.
for pr in '/clutch:watch @0123abcd9' '/clutch:watch @ffffffff'; do
  owned1
  fresh "$SF"
  stp "$T/run" "$(crons "$pr")"
  blocked "S2b [$pr]"
done

# S3: stop_hook_active true, either spacing.
for a in '"stop_hook_active":true' '"stop_hook_active": true'; do
  owned1
  fresh "$SF"
  stp "$T/run" "{\"session_id\":\"$ID\",$a,\"session_crons\":[]}"
  quiet "S3 [$a]"
done

# S4: only untagged and peer-tagged waits never block.
seed
add 100 'proj wait: gh:o/r#1 b1 untagged wait'
add 90 'proj wait: gh:o/r#2 b1 @ffffffff peer wait'
fresh "$SF"
stp "$T/run" "$IN"
quiet S4

# S7: CLUTCH_WATCH=off with a session_id gives the same stdout and rc as the
# same stop.sh fed the input without session_id, bell-ready fixture.
owned1
fresh "$BF"
stp "$T/run" '{"stop_hook_active":false,"session_crons":[]}'
BASE_OUT=$OUT BASE_RC=$RC
[ -n "$BASE_OUT" ] || { echo "FAIL: S7 -- bell fixture printed nothing (vacuous)"; fail=1; }
owned1
fresh "$BF"
WATCH=off
stp "$T/run" "$IN"
WATCH=''
[ "$OUT" = "$BASE_OUT" ] && [ "$RC" = "$BASE_RC" ] \
  || { echo "FAIL: S7 -- off rc $RC [$OUT] vs no-session_id rc $BASE_RC [$BASE_OUT]"; fail=1; }
# S12 (S7 control): watch on, same input: only the block line, no bell.
owned1
fresh "$BF"
stp "$T/run" "$IN"
blocked S12
grep -q '^emit' "$T/run/.clutch/session-state" && { echo "FAIL: S12 -- bell recorded an emit"; fail=1; }

# S8: empty, non-JSON and truncated stdin: no block, rc 0.
for j in '' 'not json' "{\"session_id\":\"0123abcd-45" "{\"session_id\":\"$ID\",\"session_cr"; do
  owned1
  fresh "$SF"
  stp "$T/run" "$j"
  quiet "S8 [$j]"
done

# S9: outside git the gate still blocks.
owned1
stp "$T/plain" "$IN"
blocked S9

# S10: no session_crons key (registry unreachable): no block.
owned1
fresh "$SF"
stp "$T/run" "{\"session_id\":\"$ID\",\"stop_hook_active\":false}"
quiet S10

# S11: the record cannot be written: no block, rc 0.
owned1
: > "$HOME/.clutch/watch"
fresh "$SF"
stp "$T/run" "$IN"
quiet S11

# S13: no session_id: no block.
owned1
fresh "$SF"
stp "$T/run" '{"stop_hook_active":false,"session_crons":[]}'
quiet S13

# S14: an owned wait closed by moved: on its ref: no block.
owned1
add 50 'proj moved: gh:o/r#1 merged'
fresh "$SF"
stp "$T/run" "$IN"
quiet S14

# docin <message> <session_crons array>: a Stop input in the docs key order,
# last_assistant_message and background_tasks before session_crons.
docin() {
  printf '{"session_id":"%s","transcript_path":"/t/x.jsonl","cwd":"/c","hook_event_name":"Stop","stop_hook_active":false,"last_assistant_message":"%s","background_tasks":[],"session_crons":%s}' "$ID" "$1" "$2"
}
WCRON='{"id":"c9","schedule":"*/15 8-21 * * *","recurring":true,"prompt":"/clutch:watch @0123abcd"}'

# S2c: a message that mentions the watch prompt is not an armed watch.
owned1
fresh "$SF"
stp "$T/run" "$(docin 'Armed: prompt `/clutch:watch @0123abcd` now' '[]')"
blocked S2c

# S15: a cron prompt over 1000 chars carries "... [+N chars]" with a ];
# the armed watch after it still counts.
LONGP="$(head -c 1000 /dev/zero | tr '\0' 'p')… [+250 chars]"
owned1
fresh "$SF"
# Built outside $(...): bash 3.2 brace-expands a {a,b} there despite the quotes.
LCRON='{"id":"c1","schedule":"0 9 * * *","recurring":true,"prompt":"'$LONGP'"}'
stp "$T/run" "$(docin 'done' "[$LCRON,$WCRON]")"
quiet S15

# S16: a /loop prompt that only mentions the watch is not the watch.
owned1
fresh "$SF"
stp "$T/run" "$(docin 'done' '[{"id":"c1","schedule":"*/5 * * * *","recurring":true,"prompt":"/loop 5m /clutch:watch @0123abcd"}]')"
blocked S16

# S10b: no session_crons key, but a message ending in an escaped mention of
# it: the registry is still unreachable, no block.
owned1
fresh "$SF"
stp "$T/run" "{\"session_id\":\"$ID\",\"stop_hook_active\":false,\"last_assistant_message\":\"see \\\"session_crons\"}"
quiet S10b

# S17: the user declined (blocked once), then one owned wait closes: the
# smaller set never blocks again.
seed
add 100 'proj wait: gh:o/r#1 b1 @0123abcd pr one'
add 90 'proj wait: gh:o/r#2 b1 @0123abcd pr two'
fresh "$SF"
stp "$T/run" "$IN"
blocked "S17 first"
add 50 'proj moved: gh:o/r#1 merged'
stp "$T/run" "$IN"
quiet S17
# S18: declined, then a new owned wait: blocked once, then quiet.
add 40 'proj wait: gh:o/r#3 b1 @0123abcd pr three'
stp "$T/run" "$IN"
blocked "S18 new wait"
stp "$T/run" "$IN"
quiet "S18 again"

# S19: a ~160 KB last_assistant_message full of escaped mentions finishes
# well inside the hook timeout (whole seconds: a diff of 1 or less is < 2 s).
FILL=$(i=0; while [ $i -lt 2200 ]; do printf 'lorem \\"session_crons\\":[ \\"prompt\\":\\"/clutch:watch @0123abcd\\" ] ipsum '; i=$((i + 1)); done)
for c in '[]' "[$WCRON]"; do
  owned1
  fresh "$SF"
  S19_T0=$(date +%s)
  stp "$T/run" "$(docin "$FILL" "$c")"
  S19_DT=$(($(date +%s) - S19_T0))
  [ "$S19_DT" -le 1 ] || { echo "FAIL: S19 [$c] -- ${S19_DT}s for a ${#FILL}-byte message"; fail=1; }
  if [ "$c" = '[]' ]; then blocked "S19 unarmed"; else quiet "S19 armed"; fi
done

# --- P1-P16: the silent-check gate, CLUTCH_POLL unset. An all-gh owned set
# (every ref parses as gh:<owner>/<repo>#<n>, as poll.sh reads it) is armed
# by a live poller, asked WPOLL once per line recorded in neither
# ~/.clutch/watch/<tag8> nor <tag8>.polled (the ask records in .polled), and
# asked again after a poller that ran has ended (its stale .poll removed
# first). A set with any other wait gets WCRON30 through <tag8> by the 2.16.2
# rule and never reads or removes .poll. A scripts dir that is not absolute,
# holds a byte outside [A-Za-z0-9._/~+-], or has no poll.sh gives the 2.16.2
# ask. PZ: under CLUTCH_POLL=off, stdout, rc and ~/.clutch match 75ddf0e's own
# stop.sh and prelude.sh (FAIL when unreachable).
POLL=''
wpoll() { printf '{"decision":"block","reason":"This session holds open wait loops and no watch. Start `sh %s/poll.sh @0123abcd` with the Bash tool'"'"'s run_in_background, then end the turn: it stays silent until a wait moves. If the user said not to watch them, just end the turn."}' "$1"; }
WPOLL=$(wpoll "$T/scripts")
WCRON30='{"decision":"block","reason":"This session holds open wait loops and no watch. Arm one now with CronCreate, schedule `7,37 8-21 * * *`, recurring, prompt `/clutch:watch @0123abcd`, then end the turn. If the user said not to watch them, just end the turn."}'
PP="$FP.poll"
PD="$FP.polled"
L1="$((NOW - 100)) proj wait: gh:o/r#1 b1 @0123abcd pr one"
# Stub pollers: live pids whose command line ends with poll.sh @<tag>.
mkdir -p "$T/stub"
printf 'sleep 60\n' > "$T/stub/poll.sh"
bg() { ( "$@" </dev/null >/dev/null 2>&1 & echo $! ); }
LIVE=$(bg sh "$T/stub/poll.sh" @0123abcd)
NOTPOLL=$(bg sleep 60)
DEAD=$(bg true)
trap 'kill $LIVE $NOTPOLL 2>/dev/null; chmod -R u+rwx "$T" 2>/dev/null; rm -rf "$T"' EXIT
sleep 1
# prec <pid> [<start epoch>]: a .poll naming that pid, started now (the clock
# read at the fixture, not at suite start) by default.
# OLD is a start more than one round (poll.sh's default 600 s sleep) ago.
OLD=$((NOW - 700))
prec() { mkdir -p "$HOME/.clutch/watch" && printf '%s %s\n' "$1" "${2:-$(date +%s)}" > "$PP"; }
# snap: the ~/.clutch tree, modes and contents, to prove a stop wrote nothing.
snap() { ls -lRa "$HOME" 2>/dev/null | grep -v '^total'; cat "$HOME"/.clutch/watch/* 2>/dev/null; }
same_tree() { [ "$(snap)" = "$1" ] || { echo "FAIL: $2 -- the stop changed ~/.clutch"; fail=1; }; }
mixed() { owned1; add 90 'proj wait: slack:C1/1.2 1.2 @0123abcd thread'; }
cronsch() {
  printf '{"session_id":"%s","stop_hook_active":false,"session_crons":[{"id":"c1","cron":"%s","prompt":"/clutch:watch @0123abcd","recurring":true}]}' "$ID" "$1"
}
PL1="$T/plain"

# P1: an all-gh set, no .poll, no cron: WPOLL naming the staged scripts dir;
# the line lands in .polled, never in <tag8>; the next stop is quiet.
owned1
stp "$PL1" "$IN"
is P1 0 "$WPOLL"
[ "$(cat "$PD" 2>/dev/null)" = "$L1" ] || { echo "FAIL: P1 -- .polled [$(cat "$PD" 2>/dev/null)]"; fail=1; }
[ ! -e "$FP" ] || { echo "FAIL: P1 -- <tag8> written"; fail=1; }
stp "$PL1" "$IN"
quiet "P1 again"
# P2: a live poller for the tag arms the set: quiet, nothing recorded.
owned1
prec "$LIVE"
B=$(snap); stp "$PL1" "$IN"; quiet P2; same_tree "$B" P2
# P3: lines in .polled and the .poll of a dead pid that ran a full round
# (started over 600 s ago): .poll removed, WPOLL anyway.
# P3b: then quiet, a declined restart is not asked again.
# P4: a reused non-poller pid is the same.
for pid in "$DEAD" "$NOTPOLL"; do
  owned1
  stp "$PL1" "$IN"
  prec "$pid" "$OLD"
  stp "$PL1" "$IN"
  is "P3/P4 restart [$pid]" 0 "$WPOLL"
  [ ! -e "$PP" ] || { echo "FAIL: P3 [$pid] -- .poll left"; fail=1; }
  [ "$(cat "$PD" 2>/dev/null)" = "$L1" ] || { echo "FAIL: P3 [$pid] -- .polled [$(cat "$PD" 2>/dev/null)], want one line"; fail=1; }
  stp "$PL1" "$IN"
  quiet "P3b after restart [$pid]"
done
# P3c: after that restart ask, a restarted poller that died young (fresh
# start, no wake) leaves a dead .poll: quiet, .poll removed, and the next
# stop, with no .poll left, is quiet too. Asked once per poller that ran.
owned1
stp "$PL1" "$IN"
prec "$DEAD" "$OLD"
stp "$PL1" "$IN"
is "P3c restart ask" 0 "$WPOLL"
prec "$DEAD"
stp "$PL1" "$IN"
quiet "P3c young death"
[ ! -e "$PP" ] || { echo "FAIL: P3c -- young dead .poll left"; fail=1; }
stp "$PL1" "$IN"
quiet "P3c again"
# P3d: a young dead poller that woke (.woke appended after its .poll): WPOLL
# once, the restart after a wake whose PR merged; then quiet.
owned1
stp "$PL1" "$IN"
prec "$DEAD"
touch -t 202001010000 "$PP"
printf 'gh:o/r#1 2026-01-01T00:00:00Z\n' >> "$FP.woke"
stp "$PL1" "$IN"
is "P3d young wake" 0 "$WPOLL"
stp "$PL1" "$IN"
quiet "P3d again"
# P3f: a wake in the same second as the start (equal mtimes) counts as a wake.
owned1
stp "$PL1" "$IN"
prec "$DEAD"
printf 'gh:o/r#1 2026-01-01T00:00:00Z\n' >> "$FP.woke"
touch -r "$PP" "$FP.woke"
stp "$PL1" "$IN"
is "P3f same-second wake" 0 "$WPOLL"
# P3e: a round is the poller's own sleep: CLUTCH_POLL_SLEEP=60 and a start
# 100 s ago is a full round: WPOLL.
owned1
stp "$PL1" "$IN"
prec "$DEAD" "$((NOW - 100))"
CLUTCH_POLL_SLEEP=60; export CLUTCH_POLL_SLEEP
stp "$PL1" "$IN"
unset CLUTCH_POLL_SLEEP
is "P3e CLUTCH_POLL_SLEEP" 0 "$WPOLL"
# P3g: a .poll line clutch_poll_alive calls malformed, or a start that is not
# a plain 1-12 digit epoch, has no start: never young, WPOLL once, then quiet.
for line in "abc $NOW" "0 $NOW" "$DEAD 09" "$DEAD 99999999999999999999" "$DEAD $NOW 1 2"; do
  owned1
  stp "$PL1" "$IN"
  mkdir -p "$HOME/.clutch/watch" && printf '%s\n' "$line" > "$PP"
  stp "$PL1" "$IN"
  is "P3g malformed .poll [$line]" 0 "$WPOLL"
  stp "$PL1" "$IN"
  quiet "P3g again [$line]"
done
# P3h: under dash an oversized start still asks once with rc 0.
if ! command -v dash >/dev/null 2>&1; then
  echo "SKIP: P3h (no dash)"
else
  owned1
  stp "$PL1" "$IN"
  prec "$DEAD" 99999999999999999999
  OUT=$(cd "$PL1" && printf '%s' "$IN" | CLUTCH_WATCH=$WATCH CLUTCH_POLL=$POLL GIT_CEILING_DIRECTORIES=$T dash "$T/scripts/stop.sh" 2>"$T/err"); RC=$?
  is "P3h dash oversized start (dash stderr [$(cat "$T/err")])" 0 "$WPOLL"
fi
# P3i: the empty .woke a poller creates in its start second is not a wake:
# a young death with it is quiet.
owned1
stp "$PL1" "$IN"
prec "$DEAD"
: > "$FP.woke"
touch -r "$PP" "$FP.woke"
stp "$PL1" "$IN"
quiet "P3i empty .woke"
rm -f "$FP.woke"
# P3j: CLUTCH_POLL_SLEEP that is not 1-5 digits >= 1 reads as 600: a young
# death stays quiet.
for nap in abc 0 00 999999; do
  owned1
  stp "$PL1" "$IN"
  rm -f "$FP.woke"
  prec "$DEAD" "$(($(date +%s) - 100))"
  CLUTCH_POLL_SLEEP=$nap; export CLUTCH_POLL_SLEEP
  OUT=$(cd "$PL1" && printf '%s' "$IN" | CLUTCH_WATCH=$WATCH CLUTCH_POLL=$POLL GIT_CEILING_DIRECTORIES=$T sh "$T/scripts/stop.sh" 2>&1); RC=$?
  unset CLUTCH_POLL_SLEEP
  is "P3j CLUTCH_POLL_SLEEP=$nap (stderr included)" 0 ''
done
# P3k: the 5-digit edge of the round: CLUTCH_POLL_SLEEP=99999 is kept (a
# start 700 s ago died young: quiet), 100000 reads as 600 (not young: WPOLL).
for nap in 99999 100000; do
  owned1
  stp "$PL1" "$IN"
  rm -f "$FP.woke"
  prec "$DEAD" "$OLD"
  CLUTCH_POLL_SLEEP=$nap; export CLUTCH_POLL_SLEEP
  stp "$PL1" "$IN"
  unset CLUTCH_POLL_SLEEP
  if [ "$nap" = 99999 ]; then quiet "P3k CLUTCH_POLL_SLEEP=$nap"; else is "P3k CLUTCH_POLL_SLEEP=$nap" 0 "$WPOLL"; fi
done
# P3l: a young death whose .poll cannot be removed (~/.clutch/watch 555) is
# not read as dropped and asks nothing: quiet, .poll left, no wait recorded.
if [ "$(id -u)" = 0 ]; then
  echo "SKIP: P3l (root writes through chmod)"
else
  owned1
  stp "$PL1" "$IN"
  add 50 'proj wait: gh:o/r#2 b1 @0123abcd pr two'
  prec "$DEAD"
  chmod 555 "$HOME/.clutch/watch"
  stp "$PL1" "$IN"
  chmod 755 "$HOME/.clutch/watch"
  quiet "P3l young .poll not removable"
  [ -e "$PP" ] || { echo "FAIL: P3l -- .poll removed"; fail=1; }
  # The failed drop asked nothing, so it recorded nothing: once the dir is
  # writable the wait is still asked.
  stp "$PL1" "$IN"
  is "P3l asked after the dir is writable" 0 "$WPOLL"
fi
# P5: any /clutch:watch @tag cron arms the set, a stale .poll included.
for c in '*/15 8-21 * * *' '*/10 8-21 * * *' '7,37 8-21 * * *'; do
  owned1
  prec "$DEAD"
  B=$(snap); stp "$PL1" "$(cronsch "$c")"; quiet "P5 [$c]"; same_tree "$B" "P5 [$c]"
done
# P6: gh and slack waits: WCRON30, recorded in <tag8>, never in .polled.
mixed
stp "$PL1" "$IN"
is P6 0 "$WCRON30"
[ "$(grep -c '' "$FP" 2>/dev/null)" = 2 ] || { echo "FAIL: P6 -- <tag8> [$(cat "$FP" 2>/dev/null)]"; fail=1; }
[ ! -e "$PD" ] || { echo "FAIL: P6 -- .polled written"; fail=1; }
# P6b: a live poller never hides a new non-gh wait; .poll and the poller stay.
mixed
prec "$LIVE"
PB=$(cat "$PP")
stp "$PL1" "$IN"
is P6b 0 "$WCRON30"
[ "$(cat "$PP")" = "$PB" ] || { echo "FAIL: P6b -- .poll changed"; fail=1; }
kill -0 "$LIVE" 2>/dev/null || { echo "FAIL: P6b -- the stub poller is gone"; fail=1; }
# P6c: all recorded in <tag8>, stale .poll: quiet, .poll untouched.
# P6d: the same with a live poller: quiet, nothing written.
for pid in "$DEAD" "$LIVE"; do
  mixed
  stp "$PL1" "$IN"
  prec "$pid"
  B=$(snap); stp "$PL1" "$IN"; quiet "P6c/P6d [$pid]"; same_tree "$B" "P6c/P6d [$pid]"
done
# P6e: a gh ref poll.sh cannot parse is not gh (WCRON30); a trailing comma
# parses, as the poller strips it (WPOLL).
for r in 'gh:o/r#' 'gh:o/r#1x' 'gh:bad#1' 'gh:o/r/s#1'; do
  seed
  add 100 "proj wait: $r b1 @0123abcd odd"
  stp "$PL1" "$IN"
  is "P6e [$r]" 0 "$WCRON30"
done
seed
add 100 'proj wait: gh:o/r#1, b1 @0123abcd comma'
stp "$PL1" "$IN"
is "P6e [gh:o/r#1,]" 0 "$WPOLL"
# P7: slack only: WCRON30.
seed
add 100 'proj wait: slack:C1/1.2 1.2 @0123abcd thread'
stp "$PL1" "$IN"
is P7 0 "$WCRON30"
# P8: CLUTCH_WATCH=off: quiet, nothing written.
owned1
WATCH=off
B=$(snap); stp "$PL1" "$IN"; quiet P8; same_tree "$B" P8
WATCH=''
if [ "$(id -u)" = 0 ]; then
  echo "SKIP: P9, P11, P12, P12b, P12c, P12d modes (root reads through chmod)"
else
  # P9: liveness cannot tell (.poll mode 000): quiet, nothing written.
  owned1
  prec "$LIVE"
  chmod 000 "$PP"
  B=$(snap); stp "$PL1" "$IN"; quiet P9; same_tree "$B" P9
  chmod 644 "$PP"
  # P11: the stale .poll cannot be removed: no ask.
  owned1
  stp "$PL1" "$IN"
  prec "$DEAD" "$OLD"
  chmod 555 "$HOME/.clutch/watch"
  stp "$PL1" "$IN"
  chmod 755 "$HOME/.clutch/watch"
  quiet P11
  [ -e "$PP" ] || { echo "FAIL: P11 -- .poll gone"; fail=1; }
  # P12: .polled cannot be written: no ask.
  owned1
  mkdir -p "$HOME/.clutch/watch"
  : > "$PD"
  chmod 444 "$PD"
  stp "$PL1" "$IN"
  chmod 644 "$PD"
  quiet P12
  # P12b: .polled unreadable while <tag8> reads: cannot tell, no ask.
  owned1
  mkdir -p "$HOME/.clutch/watch"
  printf 'other\n' > "$FP"
  : > "$PD"
  chmod 000 "$PD"
  stp "$PL1" "$IN"
  chmod 644 "$PD"
  quiet P12b
  [ "$(cat "$FP")" = other ] || { echo "FAIL: P12b -- <tag8> written"; fail=1; }
  # P12c: lines in .polled, .polled mode 000, a dead .poll that ran a round:
  # cannot tell, no ask (cannot-tell never blocks).
  owned1
  stp "$PL1" "$IN"
  prec "$DEAD" "$OLD"
  chmod 000 "$PD"
  stp "$PL1" "$IN"
  chmod 644 "$PD"
  quiet P12c
  # P12d: a dead .poll that ran a round, a new line, .polled not writable:
  # no ask, and .poll stays for the next stop (removed only when the ask prints).
  owned1
  mkdir -p "$HOME/.clutch/watch"
  : > "$PD"
  chmod 444 "$PD"
  prec "$DEAD" "$OLD"
  stp "$PL1" "$IN"
  chmod 644 "$PD"
  quiet P12d
  [ -e "$PP" ] || { echo "FAIL: P12d -- .poll removed without an ask"; fail=1; }
fi
# P10: a scripts dir with a space, a quote, a $ or an é, or with no poll.sh:
# the 2.16.2 ask, recorded in <tag8>. A relative path is the same.
for d in "$T/sp ace" "$T/q\"uote" "$T/d\$ollar" "$T/accé" "$T/nopoll"; do
  mkdir -p "$d/scripts"
  cp "$T/scripts/prelude.sh" "$T/scripts/stop.sh" "$d/scripts/"
  [ "$d" = "$T/nopoll" ] || cp "$T/scripts/poll.sh" "$d/scripts/"
  owned1
  OUT=$(cd "$PL1" && printf '%s' "$IN" | LC_ALL=en_US.UTF-8 GIT_CEILING_DIRECTORIES=$T sh "$d/scripts/stop.sh" 2>/dev/null); RC=$?
  blocked "P10 [$d]"
  [ "$(cat "$FP" 2>/dev/null)" = "$L1" ] || { echo "FAIL: P10 [$d] -- <tag8> not recorded"; fail=1; }
done
owned1
OUT=$(cd "$T" && printf '%s' "$IN" | GIT_CEILING_DIRECTORIES=$T sh scripts/stop.sh 2>/dev/null); RC=$?
blocked "P10 relative"
# P10b: _ and + are allowed (macOS TMPDIR paths hold them).
d="$T/a_b+c"
mkdir -p "$d/scripts"
cp "$T/scripts/prelude.sh" "$T/scripts/stop.sh" "$T/scripts/poll.sh" "$d/scripts/"
owned1
OUT=$(cd "$PL1" && printf '%s' "$IN" | LC_ALL=en_US.UTF-8 GIT_CEILING_DIRECTORIES=$T sh "$d/scripts/stop.sh" 2>/dev/null); RC=$?
is P10b 0 "$(wpoll "$d/scripts")"
# P13: no session_id: quiet. S3, S10 and S8 in default mode: quiet.
owned1
stp "$PL1" '{"stop_hook_active":false,"session_crons":[]}'
quiet P13
for j in "{\"session_id\":\"$ID\",\"stop_hook_active\":true,\"session_crons\":[]}" \
  "{\"session_id\":\"$ID\",\"stop_hook_active\":false}" '' "{\"session_id\":\"$ID\",\"session_cr"; do
  owned1
  stp "$PL1" "$j"
  quiet "P13 S3/S10/S8 default [$j]"
done
# P14: S19 in default mode: a ~160 KB message within 1 s; WPOLL or quiet.
for c in '[]' "[$WCRON]"; do
  owned1
  P14_T0=$(date +%s)
  stp "$PL1" "$(docin "$FILL" "$c")"
  P14_DT=$(($(date +%s) - P14_T0))
  [ "$P14_DT" -le 1 ] || { echo "FAIL: P14 [$c] -- ${P14_DT}s"; fail=1; }
  if [ "$c" = '[]' ]; then is "P14 unarmed" 0 "$WPOLL"; else quiet "P14 armed"; fi
done
# P15: upgrade: a gh line 2.16.2 recorded (asked or declined): quiet, nothing written.
owned1
mkdir -p "$HOME/.clutch/watch"
printf '%s\n' "$L1" > "$FP"
B=$(snap); stp "$PL1" "$IN"; quiet P15; same_tree "$B" P15

# P16 and PZ need 75ddf0e (2.16.2) staged from git history.
mkdir -p "$T/base/scripts"
for f in stop prelude; do
  git -C "$HERE/.." show "75ddf0e:scripts/$f.sh" > "$T/base/scripts/$f.sh" 2>/dev/null \
    || { echo "FAIL: 75ddf0e not reachable"; exit 1; }
done
# P16: revert after a WPOLL ask: 2.16.2's own stop.sh on the same HOME asks */10.
owned1
stp "$PL1" "$IN"
is "P16 ask" 0 "$WPOLL"
OUT=$(cd "$PL1" && printf '%s' "$IN" | GIT_CEILING_DIRECTORIES=$T sh "$T/base/scripts/stop.sh" 2>/dev/null); RC=$?
blocked "P16 2.16.2 after the poller ask"
# pz <label> <json>: from the current HOME, 75ddf0e and the new stop.sh under
# CLUTCH_POLL=off agree on stdout, rc and the ~/.clutch tree.
tree() { (cd "$1" && find . -print | LC_ALL=C sort && find . -type f -exec cat {} + 2>/dev/null); }
pz() {
  rm -rf "$T/pzh" && cp -pR "$HOME" "$T/pzh"
  BO=$(cd "$PL1" && printf '%s' "$2" | HOME="$T/pzh" GIT_CEILING_DIRECTORIES=$T sh "$T/base/scripts/stop.sh" 2>&1); BR=$?
  NO=$(cd "$PL1" && printf '%s' "$2" | CLUTCH_POLL=off GIT_CEILING_DIRECTORIES=$T sh "$T/scripts/stop.sh" 2>&1); NR=$?
  [ "$NO" = "$BO" ] && [ "$NR" = "$BR" ] || { echo "FAIL: PZ $1 -- rc $NR [$NO] vs 75ddf0e rc $BR [$BO]"; fail=1; }
  [ "$(tree "$HOME")" = "$(tree "$T/pzh")" ] || { echo "FAIL: PZ $1 -- ~/.clutch differs from 75ddf0e"; fail=1; }
}
owned1; pz "gh only" "$IN"
case $NO in *'*/10 8-21'*) ;; *) echo "FAIL: PZ gh only -- no */10 ask, parity is vacuous"; fail=1 ;; esac
mixed; pz mixed "$IN"
seed; add 100 'proj wait: slack:C1/1.2 1.2 @0123abcd thread'; pz "slack only" "$IN"
owned1; prec "$DEAD"; pz "stale .poll" "$IN"
owned1; mkdir -p "$HOME/.clutch/watch"; printf '%s\n' "$L1" > "$PD"; pz ".polled only" "$IN"
owned1; pz "armed" "$(cronsch '*/10 8-21 * * *')"
owned1; mkdir -p "$HOME/.clutch/watch"; printf 'last %s\n' "$((NOW - 600))" > "$FP.beat"; pz "ops record" "$IN"
pz "ops record, second stop" "$IN"

[ "$fail" -eq 0 ] || exit 1
echo PASS
