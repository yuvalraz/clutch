#!/bin/sh
# Fan-out at SessionStart: an Orca-dispatched worker's first prompt is not
# the dispatch preamble (the anchor's ask comes first), so the anchor itself
# recognises the worker. Where it would ask, and only when CLUTCH_FANOUT is
# not off, ORCA_TERMINAL_HANDLE is term_ or structworker_ plus letters, digits and hyphens,
# and `orca orchestration worker-list --json` (bounded, rc 0) lists a live,
# unfinished worker whose terminal is exactly that handle, it prints the dispatch's declared
# line instead of the ask, writes the craft gear to the session's tempo with
# a fanout-anchor marker beside it and appends the intents record line. Every other case (a user's own Orca pane,
# no orca, a failing, garbled or hung orca, a malformed handle, FANOUT off,
# a geared or continuing session) leaves the anchor's output byte-identical
# and calls orca only where the ask would print. A stub orca stands in.
set -u
unset CLUTCH_FANOUT CLUTCH_GUESS CLUTCH_INVESTIGATE CLUTCH_PER_SESSION CLUTCH_WATCH CLUTCH_PLAIN CLAUDE_PLUGIN_ROOT ORCA_TERMINAL_HANDLE

T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
HERE=$(cd "$(dirname "$0")" && pwd)
A="$HERE/../scripts/anchor.sh"
GIT_CEILING_DIRECTORIES=$T
export GIT_CEILING_DIRECTORIES

SID=abcdef12-3456-7890-abcd-ef1234567890
H=term_0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0
SH=structworker_84f32117-5c27-41aa-9db8-564cae05eac5
DECL='clutch focus: build, declared by the dispatch. Do not ask the session-start intent question; it is answered. Go straight to the task.'
FAILS=0
fail() { printf 'FAIL: %s\n' "$*"; FAILS=$((FAILS + 1)); }

# The stub: logs every call, answers only worker-list --json, as STUB says.
mkdir -p "$T/stub"
cat > "$T/stub/orca" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$STUBLOG"
[ "$*" = "orchestration worker-list --json" ] || exit 2
case $STUB in
  hang) exec /bin/sleep 30 ;;
  fail) printf '%s\n' "$STUB_OUT"; exit 1 ;;
  *) printf '%s\n' "$STUB_OUT" ;;
esac
EOF
chmod +x "$T/stub/orca"
STUBLOG="$T/stub.log"
export STUBLOG
# worker-list as Orca prints it: compact, the handle's row still starting.
wl() {
  printf '{"ok":true,"result":{"workers":[{"dispatchId":"ctx_1","taskId":"task_1","state":"ready","terminal":"term_aaaa-1111"},{"dispatchId":"ctx_2","taskId":"task_2","state":"starting","terminal":"%s"}]}}' "$1"
}

fresh() {
  rm -rf "$T/repo" "$T/home" "$T/plain" "$STUBLOG"
  mkdir -p "$T/repo" "$T/home/.clutch" "$T/plain"
  git -C "$T/repo" init -q
}

# run <dir> <source> [env assignments...]: the real anchor; sets OUT and RC.
# PATH holds the stub and the system tools only, never the real orca.
run() {
  R_D=$1; R_S=$2; shift 2
  R_IN=$(printf '{"session_id":"%s","source":"%s"}' "$SID" "$R_S")
  OUT=$(cd "$R_D" && printf '%s' "$R_IN" | env HOME="$T/home" PATH="$T/stub:/usr/bin:/bin" "$@" sh "$A" 2>"$T/err"); RC=$?
  if [ "$RC" = 139 ]; then
    OUT=$(cd "$R_D" && printf '%s' "$R_IN" | env HOME="$T/home" PATH="$T/stub:/usr/bin:/bin" "$@" sh "$A" 2>"$T/err"); RC=$?
  fi
  [ "$RC" = 0 ] || fail "anchor exited $RC in $R_D"
  [ -s "$T/err" ] && fail "anchor stderr: $(head -3 "$T/err")"
  return 0
}
intents() { cat "$T/home/.clutch/intents" 2>/dev/null; }
calls() { cat "$STUBLOG" 2>/dev/null; }
lastline() { printf '%s\n' "$1" | tail -n 1; }
allbut() { printf '%s\n' "$1" | sed '$d'; }

# Today's output, in a repo and in a plain folder: no handle at all.
fresh; run "$T/repo" startup; BASE=$OUT
case $(lastline "$BASE") in 'Intent for this session: '*) ;; *) fail "baseline does not end with the ask: $(lastline "$BASE")" ;; esac
fresh; run "$T/plain" startup; PBASE=$OUT
case $(lastline "$PBASE") in 'Intent for this session: '*) ;; *) fail "plain baseline does not end with the ask" ;; esac

# 1. worker in a repo: the ask's line becomes the declared line, nothing
# else moves; the session's own tempo reads craft; one record.
fresh
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1 last line is not the declared line: $(lastline "$OUT")"
[ "$(allbut "$OUT")" = "$(allbut "$BASE")" ] || fail "1 lines before the declared line differ from today"
case $OUT in *'Intent for this session'*) fail "1 worker still asked" ;; esac
[ "$(cat "$T/repo/.clutch/s/abcdef12/tempo" 2>/dev/null)" = craft ] || fail "1 session tempo is '$(cat "$T/repo/.clutch/s/abcdef12/tempo" 2>/dev/null)' (want craft)"
[ "$(intents)" = "repo build" ] || fail "1 intents record is '$(intents)'"
[ "$(calls)" = "orchestration worker-list --json" ] || fail "1 orca calls: $(calls)"
# the anchor marks the gear it declared, so a dispatch's clutch-focus can replace it once
[ "$(cat "$T/repo/.clutch/s/abcdef12/fanout-anchor" 2>/dev/null)" = build ] || fail "1 no fanout-anchor marker beside the tempo"

# 1d. a live worker as Orca really lists it: ready, live, terminal retained
fresh
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT='{"ok":true,"result":{"workers":[{"dispatchId":"ctx_3","taskId":"task_3","state":"ready","outcome":"in_progress","liveness":"live","terminal":"'"$H"'","terminalState":"retained","host":"local"}]}}'
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1d live retained worker: $(lastline "$OUT")"

# 1e. a reused terminal: an old finished row and a new starting row for the handle
fresh
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT='{"ok":true,"result":{"workers":[{"dispatchId":"ctx_4","state":"starting","terminal":"'"$H"'"},{"dispatchId":"ctx_5","state":"succeeded","liveness":"exited","terminal":"'"$H"'","terminalState":"released"}]}}'
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1e reused terminal: $(lastline "$OUT")"

# 1f. Orca's structured workers: the handle is structworker_, not term_
fresh
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$SH" STUB_OUT="$(wl "$SH")"
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1f structured worker: $(lastline "$OUT")"
[ "$(cat "$T/repo/.clutch/s/abcdef12/tempo" 2>/dev/null)" = craft ] || fail "1f session tempo is not craft"
[ "$(cat "$T/repo/.clutch/s/abcdef12/fanout-anchor" 2>/dev/null)" = build ] || fail "1f no fanout-anchor marker"
[ "$(intents)" = "repo build" ] || fail "1f intents record is '$(intents)'"

# 1b. clear asks like startup
fresh
run "$T/repo" clear ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1b clear: $(lastline "$OUT")"

# 1c. per-session off: the folder-wide tempo
fresh
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")" CLUTCH_PER_SESSION=off
[ "$(lastline "$OUT")" = "$DECL" ] || fail "1c per-session off: $(lastline "$OUT")"
[ "$(cat "$T/repo/.clutch/tempo" 2>/dev/null)" = craft ] || fail "1c folder tempo is not craft"
[ -f "$T/repo/.clutch/fanout-anchor" ] || fail "1c no folder-wide fanout-anchor marker"

# 2. worker in a plain folder: the declared line and the record, no .clutch
fresh
run "$T/plain" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ "$(lastline "$OUT")" = "$DECL" ] || fail "2 plain last line: $(lastline "$OUT")"
[ "$(allbut "$OUT")" = "$(allbut "$PBASE")" ] || fail "2 plain lines before the declared line differ"
[ -e "$T/plain/.clutch" ] && fail "2 created .clutch in a plain folder"
[ "$(intents)" = "plain build" ] || fail "2 intents record is '$(intents)'"

# 3. no ~/.clutch: still declared, no record, ~/.clutch not created
fresh
rm -rf "$T/home/.clutch"
run "$T/repo" startup ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ "$(lastline "$OUT")" = "$DECL" ] || fail "3 no ~/.clutch: $(lastline "$OUT")"
[ -e "$T/home/.clutch" ] && fail "3 created ~/.clutch"

# parity <case> <dir> <base> [env...]: today's output, no tempo, no record.
parity() {
  P_C=$1; P_D=$2; P_B=$3; shift 3
  fresh
  run "$P_D" startup "$@"
  [ "$OUT" = "$P_B" ] || fail "$P_C output differs from today: $(lastline "$OUT")"
  [ -e "$T/repo/.clutch/s/abcdef12/tempo" ] && fail "$P_C wrote a tempo"
  [ -e "$T/home/.clutch/intents" ] && fail "$P_C wrote an intents record"
  [ -e "$T/repo/.clutch/s/abcdef12/fanout-anchor" ] && fail "$P_C wrote a fanout-anchor marker"
  return 0
}

# 4. a user's own Orca pane: the list holds other handles only, including
# one the handle is a prefix of and one that is a prefix of the handle
parity 4 "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "${H}0")"
parity 4b "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "${H%?}")"
parity 4c "$T/plain" "$PBASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT='{"ok":true,"result":{"workers":[]}}'

# 4d. the handle's worker row is finished or its pane gone: the user's pane now
row() { printf '{"ok":true,"result":{"workers":[{"dispatchId":"ctx_6","taskId":"task_6",%s,"terminal":"%s"}]}}' "$1" "$H"; }
parity 4d "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(row '"state":"succeeded","liveness":"exited","terminalState":"released"')"
parity 4e "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(row '"state":"succeeded","outcome":"done","liveness":"live","terminalState":"retained"')"
for ST in failed stopped abandoned stop_unknown; do
  parity "4f $ST" "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(row '"state":"'"$ST"'","liveness":"live","terminalState":"retained"')"
done
parity 4g "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(row '"state":"ready","liveness":"exited","terminalState":"retained"')"
parity 4h "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(row '"state":"ready","liveness":"live","terminalState":"released"')"

# 4i. a structured worker's finished, exited or missing row still asks
srow() { printf '{"ok":true,"result":{"workers":[{"dispatchId":"ctx_7","taskId":"task_7",%s,"terminal":"%s"}]}}' "$1" "$SH"; }
parity 4i "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$SH" STUB_OUT="$(srow '"state":"succeeded","liveness":"live","terminalState":"retained"')"
parity 4j "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$SH" STUB_OUT="$(srow '"state":"ready","liveness":"exited","terminalState":"retained"')"
parity 4k "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$SH" STUB_OUT="$(wl "$H")"

# 5. orca absent, failing, garbled or hung
fresh
OUT=$(cd "$T/repo" && printf '{"session_id":"%s","source":"startup"}' "$SID" | env HOME="$T/home" PATH=/usr/bin:/bin ORCA_TERMINAL_HANDLE="$H" sh "$A" 2>/dev/null)
[ "$OUT" = "$BASE" ] || fail "5 orca absent differs from today"
parity 5b "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB=fail STUB_OUT="$(wl "$H")"
parity 5c "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT='<html>502 Bad Gateway</html>'
parity 5d "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB_OUT=''
S0=$(date +%s)
parity 5e "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$H" STUB=hang STUB_OUT="$(wl "$H")"
S1=$(date +%s)
[ $((S1 - S0)) -le 6 ] || fail "5e a hung orca held the anchor $((S1 - S0)) s"

# 6. malformed handles: today's output and no orca call, whatever orca says
for BAD in 'term_' 'xterm_abc' "\"$H\"" "$H\"" 'term_a b' 'term_a/b' "term_a;id" "$H
term_b" 'TERM_abc' 'structworker_' 'structworker_a b' 'structworker_a"b' 'worker_abc' 'structworker_term_a'; do
  parity "6 '$BAD'" "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE="$BAD" STUB_OUT="$(wl "$BAD")"
  [ -z "$(calls)" ] || fail "6 '$BAD' called orca"
done

# 6b. a non-ASCII handle under a UTF-8 locale, where a range class can match it
parity "6b term_aé" "$T/repo" "$BASE" ORCA_TERMINAL_HANDLE='term_aé' LC_ALL=en_US.UTF-8 STUB_OUT="$(wl 'term_aé')"
[ -z "$(calls)" ] || fail "6b non-ASCII handle called orca"

# 7. CLUTCH_FANOUT=off: today's output, no call
parity 7 "$T/repo" "$(fresh; run "$T/repo" startup CLUTCH_FANOUT=off; printf '%s' "$OUT")" ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")" CLUTCH_FANOUT=off
[ -z "$(calls)" ] || fail "7 FANOUT=off called orca"

# 8. no ask, no call: a geared session (resume keeps the gear) and a compaction
fresh
mkdir -p "$T/repo/.clutch"
printf 'ballmer\n' > "$T/repo/.clutch/tempo"
run "$T/repo" resume CLUTCH_PER_SESSION=off; GBASE=$OUT
rm -f "$STUBLOG"
run "$T/repo" resume CLUTCH_PER_SESSION=off ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ "$OUT" = "$GBASE" ] || fail "8 geared session output changed"
[ -z "$(calls)" ] || fail "8 geared session called orca"
[ "$(cat "$T/repo/.clutch/tempo")" = ballmer ] || fail "8 geared tempo rewritten"
fresh
run "$T/repo" compact ORCA_TERMINAL_HANDLE="$H" STUB_OUT="$(wl "$H")"
[ -z "$(calls)" ] || fail "8b compaction called orca"
case $OUT in *"$DECL"*) fail "8b compaction declared" ;; esac

# 9. the declared line is no longer than the guessed ask it can replace,
# so the anchor's worst case (injection-cap) still bounds it
WORST='Intent for this session: looks like investigate again; say go, or pick build, ideate, ops, review, or investigate. /clutch:intent sets the frame.'
[ "${#DECL}" -le "${#WORST}" ] || fail "9 declared line ${#DECL} > worst ask ${#WORST}"

# 10. docs say it
grep -qF 'the anchor declares build in place of the question (a user'"'"'s own Orca pane is still asked)' "$HERE/../README.md" || fail "10 README sentence missing"
grep -qF 'declares build at session start in place of the ask, and a clutch-focus' "$HERE/../skills/intent/SKILL.md" || fail "10 intent skill sentence missing"
grep -qF 'replaces that build once' "$HERE/../skills/intent/SKILL.md" || fail "10 intent skill override sentence missing"
grep -qF 'the terminal of a live, unfinished worker' "$HERE/../README.md" || fail "10 README live-worker sentence missing"
grep -qF 'first prompt replaces that build once' "$HERE/../README.md" || fail "10 README override sentence missing"

[ "$FAILS" = 0 ] || { echo "fanout-anchor: $FAILS failure(s)"; exit 1; }
echo "fanout-anchor: ok"
