#!/bin/sh
# Fan-out sessions (ENG-2443): a session a coordinator started carries a
# dispatch marker where a real dispatch puts it: a prompt that opens with
# the Orca worker preamble ("You are working inside Orca", after at most
# Orca's own lead-in line and a <pasted_content> opener, with "Your task ID
# is" in the preamble's first 12 lines; a clutch-focus line anywhere in it names the
# focus) or with a line "clutch-focus: <focus>". A marker mid-prompt is not
# a dispatch. With no gear
# declared, the heartbeat declares the focus itself (build by default, an
# invalid clutch-focus value falls back to build): it writes the gear to the
# session's tempo file, appends the intent record line, and leads its
# context with one line saying the focus is declared by the dispatch and not
# to ask. A normal prompt, an already-geared session and CLUTCH_FANOUT=off
# leave the output and the files exactly as before.
# python3 validates the JSON here only; the hook itself never uses it.
set -u
unset CLUTCH_FANOUT CLUTCH_TITLE CLUTCH_INVESTIGATE CLUTCH_PER_SESSION CLUTCH_WATCH CLUTCH_PLAIN

T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
HERE=$(cd "$(dirname "$0")" && pwd)
HB="$HERE/../scripts/heartbeat.sh"

SID=abcdef12-3456-7890-abcd-ef1234567890
FAILS=0
fail() { printf 'FAIL: %s\n' "$*"; FAILS=$((FAILS + 1)); }

# fresh: a scratch repo with .clutch, and a HOME whose .clutch holds no intents.
fresh() {
  rm -rf "$T/repo" "$T/home" "$T/plain"
  mkdir -p "$T/repo/.clutch" "$T/home/.clutch" "$T/plain"
  git -C "$T/repo" init -q
}

# hb <dir> <json> [env assignments...]: run the hook in <dir>.
hb() {
  HB_D=$1; HB_IN=$2; shift 2
  (cd "$HB_D" && printf '%s' "$HB_IN" | env HOME="$T/home" "$@" sh "$HB")
}

# mk <prompt json-string body>: hook input with a session_title, so the
# title feature stays out of the comparisons.
mk() {
  printf '{"session_id":"%s","cwd":"/x","hook_event_name":"UserPromptSubmit","session_title":"t","prompt":"%s"}' "$SID" "$1"
}

ctx() {
  printf '%s' "$1" | python3 -c '
import json, sys
try:
    d = json.loads(sys.stdin.buffer.read().decode("utf-8"))
except Exception:
    print("<invalid>"); sys.exit(0)
print(d["hookSpecificOutput"]["additionalContext"])'
}

intents() { cat "$T/home/.clutch/intents" 2>/dev/null; }

# The real Orca dispatch shape, abbreviated: a lead-in, a pasted brief whose
# preamble opens it, and a clutch-focus line deep in the TASK block.
LEAD='Please carry out this task from my Orca coordinator by following the brief I pasted below. \n\n<pasted_content id=\"ff45\">\n'
PRE='You are working inside Orca, a multi-agent IDE.\nYou are a dispatched worker.\nYour coordinator receives mail you send with no recipient.\nYour task ID is: task_519423f93fcc\n'
HELP='  orca orchestration send --to <id> --subject <s>\n  orca orchestration ask --question <q>\n  orca orchestration worker_done\n\n'
TAIL='\n\nYou build one change.\n</pasted_content id=\"ff45\">'
orca() { printf '%s' "$LEAD$PRE$HELP$HELP$HELP$HELP=== TASK ===\nclutch-focus: $1$TAIL"; }
ORCA=$(orca build)
# bare form: the preamble opens the prompt, no lead-in, no wrapper
BARE='You are working inside Orca, a multi-agent IDE.\nYou are a dispatched worker.\nYour task ID is: task_1\n\n=== TASK ===\nFix the parser.'
DECL='clutch focus: %s, declared by the dispatch. Do not ask the session-start intent question; it is answered. Go straight to the task.'

# declared <case> <dir> <output> <focus> <gear> <tempo file>: the fan-out shape.
declared() {
  D_CTX=$(ctx "$3")
  # shellcheck disable=SC2059
  D_WANT=$(printf "$DECL" "$4")
  case $D_CTX in
    "$D_WANT tempo gear: $5 "*) ;;
    *) fail "$1 context does not lead with the declared line and the $5 gear: $D_CTX" ;;
  esac
  [ "$(cat "$6" 2>/dev/null)" = "$5" ] || fail "$1 tempo is '$(cat "$6" 2>/dev/null)' (want $5)"
  [ "$(intents)" = "$(basename "$2") $4" ] || fail "$1 intents record is '$(intents)' (want '$(basename "$2") $4')"
}

# baseline: the hook with no input, in a clean repo, before any write.
fresh
BASE=$(hb "$T/repo" '')
case $(ctx "$BASE") in *'declared by the dispatch'* | '<invalid>') fail "baseline is not today's output: $BASE" ;; esac

# 1. Orca preamble -> build, craft, record
fresh
OUT=$(hb "$T/repo" "$(mk "$ORCA")"); RC=$?
[ "$RC" = 0 ] || fail "1 exit $RC"
declared 1 "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"

# 1b. bare Orca form -> build (e)
fresh
OUT=$(hb "$T/repo" "$(mk "$BARE")")
declared 1b "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"

# 1c. Orca fixture with clutch-focus: review deep in the TASK block -> review (d)
fresh
OUT=$(hb "$T/repo" "$(mk "$(orca review)")")
declared 1c "$T/repo" "$OUT" review espresso "$T/repo/.clutch/tempo"

# 1d. leading blank lines, the lead-in and an opener before the preamble:
# the task-ID window counts from the preamble's first line, not the prompt's
fresh
OUT=$(hb "$T/repo" "$(mk "\\n\\n\\n\\n\\n\\n\\n\\n\\n\\n$LEAD$BARE")")
declared 1d "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"

# 2. clutch-focus: ops as the first non-blank line (leading whitespace) -> ops
fresh
OUT=$(hb "$T/repo" "$(mk '\n  clutch-focus: ops\nSweep the inbox.')")
declared 2 "$T/repo" "$OUT" ops espresso "$T/repo/.clutch/tempo"
# 2b. ... or the first line inside a pasted_content opener
fresh
OUT=$(hb "$T/repo" "$(mk '<pasted_content id=\"a1\">\nclutch-focus: ops\nSweep the inbox.\n</pasted_content id=\"a1\">')")
declared 2b "$T/repo" "$OUT" ops espresso "$T/repo/.clutch/tempo"

# 3. both markers -> the clutch-focus line decides
fresh
OUT=$(hb "$T/repo" "$(mk "${BARE}\\nclutch-focus: review")")
declared 3 "$T/repo" "$OUT" review espresso "$T/repo/.clutch/tempo"
fresh
OUT=$(hb "$T/repo" "$(mk 'clutch-focus: ideate')")
declared 3b "$T/repo" "$OUT" ideate ballmer "$T/repo/.clutch/tempo"
fresh
OUT=$(hb "$T/repo" "$(mk 'clutch-focus: investigate')")
declared 3c "$T/repo" "$OUT" investigate craft "$T/repo/.clutch/tempo"

# 4. invalid clutch-focus values -> build; quotes stay valid JSON
for V in 'freefall' 'rm -rf /' 'build; echo pwned' '\"ops\"' ''; do
  fresh
  OUT=$(hb "$T/repo" "$(mk "clutch-focus: $V")")
  declared "4 '$V'" "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"
done
# CLUTCH_INVESTIGATE=off narrows the vocabulary: investigate falls back to build
fresh
OUT=$(hb "$T/repo" "$(mk 'clutch-focus: investigate')" CLUTCH_INVESTIGATE=off)
declared 4b "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"

# 5. CLUTCH_FANOUT=off -> byte-identical to today, no tempo, no record
fresh
OUT=$(hb "$T/repo" "$(mk "$ORCA")" CLUTCH_FANOUT=off)
[ "$OUT" = "$BASE" ] || fail "5 CLUTCH_FANOUT=off differs from baseline: $OUT"
[ -e "$T/repo/.clutch/tempo" ] && fail "5 CLUTCH_FANOUT=off wrote a tempo"
[ -e "$T/home/.clutch/intents" ] && fail "5 CLUTCH_FANOUT=off wrote an intents record"
OUT=$(hb "$T/plain" "$(mk "$ORCA")" CLUTCH_FANOUT=off)
[ -z "$OUT" ] || fail "5b CLUTCH_FANOUT=off outside a repo printed: $OUT"

# 6. already geared -> output identical to a marker-free prompt, tempo untouched
fresh
printf 'ballmer\n' > "$T/repo/.clutch/tempo"
WANT=$(hb "$T/repo" "$(mk 'Fix the parser.')")
OUT=$(hb "$T/repo" "$(mk "$ORCA")")
[ "$OUT" = "$WANT" ] || fail "6 geared session changed output: $OUT"
[ "$(cat "$T/repo/.clutch/tempo")" = ballmer ] || fail "6 geared tempo rewritten"
[ -e "$T/home/.clutch/intents" ] && fail "6 geared session wrote an intents record"

# 7. normal prompt, near misses, and markers mid-prompt -> no tempo, no
# record, today's output: (a) an Orca brief pasted after other text, (b) the
# ENG-2443 ticket text, (c) clutch-focus on line 3, a brief with no task ID
TICKET='Fan-out worker sessions skip the intent ask\n\nA worker an Orca coordinator dispatches gets a prompt whose preamble says \"Your task ID is\". The anchor still asks build, ideate, ops?\nSupport a clutch-focus: build line too.'
for P in 'Fix the parser.' 'Orca is down, look at it.' 'Your task ID is t-1, fix it.' \
  'please set clutch-focus: ops' 'x clutch-focus: ops' 'clutch-focus ops' \
  "Why did this worker stall? Its brief:\\n\\n$BARE" \
  "Why did this Orca worker stall? Its brief:\\n\\n$BARE" \
  "Why did this Orca worker stall? Its brief:\\n\\n<pasted_content id=\\\"b2\\\">\\n$BARE" \
  "Look at this.\\nIt came from my Orca coordinator.\\n$ORCA" \
  "$TICKET" 'Sweep the inbox.\nthanks\n  clutch-focus: ops' \
  'You are working inside Orca, a multi-agent IDE.\nFix the parser.\n\n\n\n\n\n\n\n\n\n\nYour task ID is: task_1'; do
  fresh
  OUT=$(hb "$T/repo" "$(mk "$P")")
  [ "$OUT" = "$BASE" ] || fail "7 prompt '$P' changed output: $OUT"
  [ -e "$T/repo/.clutch/tempo" ] && fail "7 prompt '$P' wrote a tempo"
  [ -e "$T/home/.clutch/intents" ] && fail "7 prompt '$P' wrote an intents record"
done

# 8. per-session folder -> the session's own tempo, the folder-wide one untouched
fresh
mkdir -p "$T/repo/.clutch/s/abcdef12"
OUT=$(hb "$T/repo" "$(mk "$ORCA")")
declared 8 "$T/repo" "$OUT" build craft "$T/repo/.clutch/s/abcdef12/tempo"
[ -e "$T/repo/.clutch/tempo" ] && fail "8 wrote the folder-wide tempo"

# 9. no .clutch yet -> created, kept out of git status
fresh
rm -rf "$T/repo/.clutch"
OUT=$(hb "$T/repo" "$(mk "$ORCA")")
declared 9 "$T/repo" "$OUT" build craft "$T/repo/.clutch/tempo"
[ -z "$(git -C "$T/repo" status --porcelain)" ] || fail "9 .clutch shows in git status"

# 10. no ~/.clutch -> no record, still declared
fresh
rm -rf "$T/home/.clutch"
OUT=$(hb "$T/repo" "$(mk "$ORCA")")
case $(ctx "$OUT") in "$(printf "$DECL" build)"*) ;; *) fail "10 no declared line: $OUT" ;; esac
[ -e "$T/home/.clutch" ] && fail "10 created ~/.clutch"

# 11. outside a clutch folder -> the declared line alone, a record, nothing written
fresh
OUT=$(hb "$T/plain" "$(mk "$ORCA")"); RC=$?
[ "$RC" = 0 ] || fail "11 exit $RC"
[ "$(ctx "$OUT")" = "$(printf "$DECL" build)" ] || fail "11 outside a repo: $OUT"
[ -e "$T/plain/.clutch" ] && fail "11 created .clutch outside a repo"
[ "$(intents)" = "plain build" ] || fail "11 intents record is '$(intents)'"
OUT=$(hb "$T/plain" "$(mk 'Fix the parser.')")
[ -z "$OUT" ] || fail "11b normal prompt outside a repo printed: $OUT"

# 13. the anchor declared build for an Orca worker (craft plus its marker):
# the dispatch's clutch-focus replaces that gear once, and the marker goes
SD="$T/repo/.clutch/s/abcdef12"
anchored() { fresh; mkdir -p "$SD"; printf 'craft\n' > "$SD/tempo"; printf 'build\n' > "$SD/fanout-anchor"; }
anchored
OUT=$(hb "$T/repo" "$(mk "$(orca review)")")
declared 13 "$T/repo" "$OUT" review espresso "$SD/tempo"
[ -e "$SD/fanout-anchor" ] && fail "13 marker left after the override"
# 13b. a build dispatch keeps craft, no second record, output as a geared session's
fresh; mkdir -p "$SD"; printf 'craft\n' > "$SD/tempo"
WANT=$(hb "$T/repo" "$(mk "$ORCA")")
anchored
OUT=$(hb "$T/repo" "$(mk "$ORCA")")
[ "$OUT" = "$WANT" ] || fail "13b build dispatch changed output: $OUT"
[ "$(cat "$SD/tempo")" = craft ] || fail "13b tempo is '$(cat "$SD/tempo")'"
[ -e "$T/home/.clutch/intents" ] && fail "13b wrote a second intents record"
[ -e "$SD/fanout-anchor" ] && fail "13b marker left"
# 13c. any first prompt consumes the marker; a later clutch-focus never overrides
anchored
hb "$T/repo" "$(mk 'Fix the parser.')" >/dev/null
[ -e "$SD/fanout-anchor" ] && fail "13c marker left after a plain prompt"
OUT=$(hb "$T/repo" "$(mk 'clutch-focus: review')")
[ "$(cat "$SD/tempo")" = craft ] || fail "13c later clutch-focus rewrote the gear"
[ -e "$T/home/.clutch/intents" ] && fail "13c later clutch-focus wrote a record"
case $(ctx "$OUT") in *'declared by the dispatch'*) fail "13c later clutch-focus declared" ;; esac

# 14. the pane's launch prompt is a bare /clutch:intent: in a worker the anchor
# declared, the declared line rides that prompt (the skill then shows no pick
# list), the gear stays, and the marker waits for the brief's clutch-focus
anchored
OUT=$(hb "$T/repo" "$(mk '/clutch:intent')")
case $(ctx "$OUT") in "$(printf "$DECL" build)"*) ;; *) fail "14 launch prompt carries no declared line: $OUT" ;; esac
[ "$(cat "$SD/tempo")" = craft ] || fail "14 tempo is '$(cat "$SD/tempo")'"
[ -e "$SD/fanout-anchor" ] || fail "14 launch prompt consumed the marker"
[ -e "$T/home/.clutch/intents" ] && fail "14 wrote a second intents record"
OUT=$(hb "$T/repo" "$(mk "$(orca review)")")
declared 14 "$T/repo" "$OUT" review espresso "$SD/tempo"
[ -e "$SD/fanout-anchor" ] && fail "14 marker left after the brief"
# 14b. a second bare form is the user's own: today's output, marker gone
fresh; mkdir -p "$SD"; printf 'craft\n' > "$SD/tempo"
WANT=$(hb "$T/repo" "$(mk '/clutch:intent')")
case $(ctx "$WANT") in *'declared by the dispatch'*) fail "14b unmarked session declared" ;; esac
anchored
hb "$T/repo" "$(mk '/clutch:intent')" >/dev/null
OUT=$(hb "$T/repo" "$(mk '/clutch:intent')")
[ "$OUT" = "$WANT" ] || fail "14b second bare form differs from today: $OUT"
[ -e "$SD/fanout-anchor" ] && fail "14b marker left"
# 14c. a named focus, or the bare form quoted in a prompt, is no launch prompt
for P in '/clutch:intent ideate' 'why \"prompt\":\"/clutch:intent\" here'; do
  anchored
  OUT=$(hb "$T/repo" "$(mk "$P")")
  case $(ctx "$OUT") in *'declared by the dispatch'*) fail "14c '$P' declared" ;; esac
  [ -e "$SD/fanout-anchor" ] && fail "14c '$P' left the marker"
done
# 14d. CLUTCH_FANOUT=off: today's output
anchored
OUT=$(CLUTCH_FANOUT=off; export CLUTCH_FANOUT; hb "$T/repo" "$(mk '/clutch:intent')")
[ "$OUT" = "$WANT" ] || fail "14d FANOUT=off differs from today: $OUT"

# 14e. any other CLUTCH_FANOUT value is on, as everywhere else
anchored
OUT=$(CLUTCH_FANOUT=on; export CLUTCH_FANOUT; hb "$T/repo" "$(mk '/clutch:intent')")
case $(ctx "$OUT") in "$(printf "$DECL" build)"*) ;; *) fail "14e FANOUT=on carries no declared line: $OUT" ;; esac
[ -e "$SD/fanout-anchor" ] || fail "14e FANOUT=on consumed the marker"

# 12. docs say what the hook does: the heartbeat row's writes, no tempo
# outside a clutch folder, the off switch, the anchored rule
R="$HERE/../README.md"; S="$HERE/../skills/intent/SKILL.md"
C="$HERE/../rules/constitution.md"; G="$HERE/../GLOSSARY.md"
pin() { grep -qF -- "$3" "$2" || fail "12 $1: missing '$3'"; }
pin readme-writes "$R" "the tempo file and one \`~/.clutch/intents\` line"
pin readme-plain "$R" 'outside a clutch folder only the record and the line, never a tempo'
pin readme-rule "$R" 'a prompt that opens with the Orca worker preamble'
pin skill-off "$S" 'unless `CLUTCH_FANOUT=off`'
pin skill-rule "$S" 'a prompt that opens with the Orca worker preamble'
pin skill-launch "$S" 'the pane'"'"'s launch prompt, not a request'
pin constitution-ask "$C" 'only when no gear is declared, nor a dispatch focus,'
pin glossary-off "$G" 'unless `CLUTCH_FANOUT=off`'

[ "$FAILS" = 0 ] || { echo "fanout: $FAILS failure(s)"; exit 1; }
echo "fanout: ok"
