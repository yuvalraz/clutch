#!/bin/sh
# Review mode: grep-pin the review skill (espresso marker, the rituals config
# home and the review-conventions key, the conventions-file contracts, the
# one-PR loop, the harvest line and its append contract, the declined-rule
# record in .clutch/session-state, the outward checkpoint, the no-count law),
# the rituals key and batch question, the tempo mentions, and review as the
# fourth intent focus (intent skill, GLOSSARY, README); then run the
# heartbeat in a scratch repo to assert that a declared espresso gear rides
# every turn and that a declined line never spends the uninvited budget, and
# the anchor to assert the startup ask names all five focuses.
# Same rc-discipline as siblings; the A/C/E/F/G wording gates are mirrored
# locally from ops.test.sh, plus a `$` + digit argument-shorthand gate.
# Overrides: REVIEW_SKILL, RITUALS_SKILL, TEMPO_SKILL, HB_FILE, INTENT_SKILL,
# GLOSSARY_FILE, README_FILE, ANCHOR_SH.
set -u
unset CLUTCH_INVESTIGATE CLUTCH_BEAT CLUTCH_WATCH CLUTCH_POLL CLUTCH_PER_SESSION CLUTCH_PLAIN ORCA_TERMINAL_HANDLE

HERE=$(cd "$(dirname "$0")" && pwd)
RV=${REVIEW_SKILL:-$HERE/../skills/review/SKILL.md}
RT=${RITUALS_SKILL:-$HERE/../skills/rituals/SKILL.md}
TP=${TEMPO_SKILL:-$HERE/../skills/tempo/SKILL.md}
HB=${HB_FILE:-$HERE/../scripts/heartbeat.sh}
I=${INTENT_SKILL:-$HERE/../skills/intent/SKILL.md}
G=${GLOSSARY_FILE:-$HERE/../GLOSSARY.md}
R=${README_FILE:-$HERE/../README.md}
A=${ANCHOR_SH:-$HERE/../scripts/anchor.sh}

fail=0
for f in "$RV" "$RT" "$TP" "$HB" "$I" "$G" "$R" "$A"; do
  [ -f "$f" ] || { echo "FAIL: missing $f"; fail=1; }
done
[ "$fail" -eq 0 ] || exit 1

# rc 0 = pin holds, 1 = pattern gone, >=2 = grep itself broke. Only 0 passes;
# everything else fails loudly.
pin() {
  file=$1; label=$2; pat=$3
  grep -q "$pat" "$file"
  rc=$?
  case $rc in
    0) ;;
    1) echo "FAIL: $label -- pattern not found: $pat"; fail=1 ;;
    *) echo "FAIL: $label -- grep error rc=$rc: $pat"; fail=1 ;;
  esac
}

# --- review skill: gear, config home, error contracts
pin "$RV" "review: espresso marker write"  '{ printf .%s.n. "espresso" > "\$F"; } 2>/dev/null'
pin "$RV" "review: marker-fail contract"   'only the re-injection is lost'
pin "$RV" "review: next PR is the gait"    'Moving from one PR to the next is the gait'
pin "$RV" "review: config home"            '\.clutch/rituals\.md'
pin "$RV" "review: conventions key"        'review-conventions:'
pin "$RV" "review: handoff to setup"       '/clutch:rituals'
pin "$RV" "review: never-scaffold config"  'Never scaffold a default config'
pin "$RV" "review: unset-key persist"      'offer to persist the answer'
pin "$RV" "review: missing file named"     'name the missing file'
pin "$RV" "review: create on a yes"        'offer to create it on a yes'
pin "$RV" "review: never create silently"  'Never create the conventions file silently'
pin "$RV" "review: continue without"       'continue without conventions'
pin "$RV" "review: loads first"            'before the first PR'
pin "$RV" "review: key-write fail loud"    'If the write fails, say so with the error; the path still holds for this session'
pin "$RV" "review: create fail loud"       'If the create fails, say so with the error'

# --- review skill: the PR loop
pin "$RV" "review: asks for a PR"          'ask which PR'
pin "$RV" "review: one PR at a time"       'One PR at a time'
pin "$RV" "review: never two open"         'Never two PRs open at once'
pin "$RV" "review: one pulse"              'one blast-radius read'
pin "$RV" "review: cites conventions"      'cites the convention it rests on'
pin "$RV" "review: checkpoint"             'checkpoint in one line naming what moved'

# --- review skill: harvest, one ignorable line, append-only on a yes
pin "$RV" "review: one proposal line"      'exactly one proposal line'
pin "$RV" "review: proposal ignorable"     'ignoring it writes nothing to the conventions file'
pin "$RV" "review: append on a yes"        'append it on a yes'
pin "$RV" "review: never queued"           'nothing is written to the conventions file and nothing is queued'
pin "$RV" "review: no re-proposal"         'never proposed again this session'
pin "$RV" "review: held rule cited"        'already in the conventions is cited, never proposed'
pin "$RV" "review: append heading"         '^## Conventions$'
pin "$RV" "review: append format"          '^- <rule, imperative, one line>\. Why: <the reason the user gave or accepted>\.$'
pin "$RV" "review: append only"            'appends only; it never rewrites or reorders'
pin "$RV" "review: append-fail contract"   'show the line so the user can paste it'
pin "$RV" "review: confirm names file"     'one line naming the file'

# --- review skill: guardrails and triggers
pin "$RV" "review: outward checkpoint"     'post on a yes'
pin "$RV" "review: reading is free"        'Reading is free'
pin "$RV" "review: gh unreachable"         'ask for the diff another way'
# Bullet text only: the Skill interactions table also names both commands.
pin "$RV" "review: tangent banks"          'goes to `/clutch:fomo` in'
pin "$RV" "review: build leaves review"    'declared with `/clutch:intent build`'
pin "$RV" "review: no counts"              'No counts'
pin "$RV" "review: no overdue framing"     'never as overdue'
pin "$RV" "review: fires when fired"       'Nothing here runs on its own'
pin "$RV" "review: never polls"            'never polls for PRs'
pin "$RV" "review: description trigger"    'hands off after a "review" answer'
pin "$RV" "review: passing mention"        'A passing "review this"'
pin "$RV" "review: proposal carries its reason" 'the rule and its reason in one line'
pin "$RV" "review: named PR outside the mode"   'outside review mode is not a trigger'

# --- review skill: the declined-rule record (OD-1 B)
pin "$RV" "review: decline hash"           'H=\$(printf .%s.n. .<the rule>. | cksum | cut -d. . -f1)'
pin "$RV" "review: decline write"          '^printf .declined %s.n. "\$H" >> "\$S"$'
pin "$RV" "review: decline check"          '^grep -qx "declined \$H" "\$S"$'
pin "$RV" "review: decline write fails"    'If the decline write fails, say so in the same turn and still do not re-offer the rule in this conversation'
pin "$RV" "review: conversation memory wins" 'only if this conversation has not already declined the rule'
pin "$RV" "review: decline root is loud"   '^ROOT=\$(git rev-parse --show-toplevel) || exit 1$'
pin "$RV" "review: decline stays loud"     'Failures here stay loud'
# The decline snippets (Step 4 fences only; the Step 0 marker stays silent by
# design) must never swallow stderr or an exit code. The gate first proves it
# reached its target: the extract must hold the decline write and the check,
# so a block moved out of Step 4 fails instead of passing vacuously.
DECL=$(awk '/^### Step 4/{s=1} /^### Step 5/{s=0} s && /^```/{f=!f; next} s && f' "$RV")
for want in "printf 'declined %s" 'grep -qx "declined'; do
  printf '%s\n' "$DECL" | grep -qF -- "$want" \
    || { echo "FAIL: review: Step 4 decline snippet missing: $want"; fail=1; }
done
# Banned: any stderr redirect (2>file, 2>&1 after a stdout redirect, 2>&-),
# both-stream &>, a closed stream >&-, and an exit code swallowed by || true,
# || :, || exit 0, or a || { block. A stdout-only >/dev/null stays allowed.
PAT_S='2>|&>|>&-|\|\| *(true|:|exit 0|\{)'
printf '%s\n' "$DECL" | grep -qE -- "$PAT_S"
case $? in
  1) ;;
  0) echo "FAIL: review: a decline snippet line silences stderr or an exit code"; fail=1 ;;
  *) echo "FAIL: review: silencer gate grep error"; fail=1 ;;
esac

# The handoff path: /clutch:intent review must be able to invoke the skill,
# so model invocation stays enabled (negative pin).
if grep -q 'disable-model-invocation: true' "$RV"; then
  echo "FAIL: review skill disables model invocation -- the handoff path is dead"
  fail=1
fi

# --- rituals and tempo: review is named where its key and gear live
pin "$RT" "rituals: review-conventions key"  '^- review-conventions:'
pin "$RT" "rituals: review batch question"   '\*\*Review conventions\*\*'
pin "$TP" "tempo: review drives espresso"    'ops drives espresso and so does review'
pin "$TP" "tempo: review names its gear"     '/clutch:review. engages espresso'
pin "$TP" "tempo: mismatch example is design" 'a design question run in espresso is treated as friction'

# The shared failed-handoff rule has its own section before the once-only
# law, not under ## Review. Each extract must find its section first.
HSEC=$(awk '/^## /{s=($0=="## When a handoff fails")} s' "$I")
RSEC=$(awk '/^## /{s=($0=="## Review")} s' "$I")
[ -n "$RSEC" ] || { echo "FAIL: intent: no ## Review section"; fail=1; }
printf '%s\n' "$HSEC" | grep -qF 'For ideate, ops, review, and investigate alike: if the handoff fails' \
  || { echo "FAIL: intent: failed-handoff rule not under ## When a handoff fails"; fail=1; }
printf '%s\n' "$RSEC" | grep -qF 'if the handoff fails' \
  && { echo "FAIL: intent: failed-handoff rule still sits under ## Review"; fail=1; }
awk '/^## When a handoff fails$/{h=NR} /^## The once-only law$/{o=NR} END{exit !(h && o && h < o)}' "$I" \
  || { echo "FAIL: intent: ## When a handoff fails must precede ## The once-only law"; fail=1; }

# --- intent, GLOSSARY, README: review is the fourth focus
pin "$I" "intent: review form"               '/clutch:intent review'
pin "$I" "intent: review handoff"            'run /clutch:review'
pin "$I" "intent: plain review answers"      'a plain "build", "ideate", "ops", "review", or "investigate" counts as an answer'
pin "$I" "intent: argument hint"             'argument-hint: "\[build | ideate | ops | review | investigate\]"'
pin "$G" "GLOSSARY: review in Intent"        'Review engages espresso'
pin "$R" "README: review command"            '/clutch:review'
pin "$R" "README: review one PR at a time"   '`/clutch:review` closes one PR at a time'
pin "$R" "README: convention on a yes"       'offers it as a convention, written on a yes'
pin "$R" "README: post on a yes"             'Each post goes out on a yes'

# --- review skill: reading discipline and review rounds end
pin "$RV" "review: reading stays lean"       'Reading stays lean'
pin "$RV" "review: failing read in full"     'a failing output is always read in full'
pin "$RV" "review: one REVISE round"         'one REVISE round'
pin "$RV" "review: fix-in-place"             'fix-in-place'
pin "$RV" "review: never ticketed"           'never ticketed'
pin "$RV" "review: governing workflow"     'When cc10x governs, its budget and final-revision proof apply'
pin "$RV" "review: no competing cap"       'Clutch adds no separate cap or exception'
pin "$RV" "review: standalone only"        'Without a governing workflow'
pin "$RV" "review: final review reserved"  'Reserve the final run for the final revision'
pin "$RV" "review: required defects block" 'Required unresolved defects keep the PR blocked'
pin "$RV" "review: fix-in-place bounded"    'fix-in-place does not bypass the budget'
pin "$RV" "review: ticket on a yes"          'filed on a yes; on a no, it is banked with `/clutch:fomo`'
pin "$RV" "review: fix is a build"           'The fix itself is a build'
pin "$R" "README: build reads lean"          'It reads lean (ranged reads, no re-reads, a failing output read in full)'
pin "$R" "README: review reads lean"         'Reading stays lean, and review rounds end the same way as in build.'
pin "$RV" "review: proto UI evidence"        'A UI PR built from a prototype needs interaction-state evidence'
pin "$RV" "review: proto hover shots"        'hover and tooltip states'
pin "$RV" "review: proto missing row"        'A missing row is a finding.'
pin "$R" "README: proto review evidence"     'A UI PR built from a prototype shows its interaction-state evidence'

# --- local mirror of the private-vocab, intent, F and G wording gates.
# Same regex strings as ops.test.sh; rc 1 = clean, 0 = leak,
# >=2 = loud grep failure.
PAT_A='javos|knowledge-ops|aipaper|daylog|MEMORY\.md|trust ledger|trust-ledger|\.claude/tempo|config/intents'
PAT_C='/intent\b|intent default'
PAT_E='fuel'
PAT_F='daemon|launchd|cron|nightly|overnight|schedul|auto-trigger'
PAT_T='HH:MM'

check_empty() {
  label=$1; shift
  hits=$(grep "$@" 2>&1)
  rc=$?
  case $rc in
    1) ;;
    0) echo "FAIL: $label"
       printf '%s\n' "$hits" | head -5
       fail=1 ;;
    *) echo "FAIL: $label -- grep error rc=$rc"
       printf '%s\n' "$hits" | head -5
       fail=1 ;;
  esac
}
check_empty "A private-vocab (review)"     -niE "$PAT_A" "$RV"
check_empty "C intent (review)"            -nE  "$PAT_C" "$RV"
check_empty "E fuel (review)"              -niE "$PAT_E" "$RV"
check_empty "F daemon (review)"            -niE "$PAT_F" "$RV"
check_empty "G template (review)"          -nF  "$PAT_T" "$RV"
# A `$` + digit in a SKILL.md body is argument shorthand and gets swallowed.
check_empty "argument shorthand (review)"  -nE '\$[0-9]' "$RV"
# Shipped prose names no employer or team.
check_empty "no company name (review)"     -niE 'brand[l]ight' "$RV"
check_empty "no company name (intent)"     -niE 'brand[l]ight' "$I"
check_empty "no company name (README)"     -niE 'brand[l]ight' "$R"
# Joined first: the old phrase wrapped across lines, which a line grep misses.
tr -s '[:space:]' ' ' < "$TP" | grep -qF 'review run in espresso'
rc=$?
case $rc in
  1) ;;
  0) echo "FAIL: tempo says a review run in espresso"; fail=1 ;;
  *) echo "FAIL: tempo review-run guard -- grep error rc=$rc"; fail=1 ;;
esac

T=$(mktemp -d) || exit 1
HOME=$T/home; export HOME
mkdir -p "$HOME"
trap 'rm -rf "$T"' EXIT
printf 'a javos /intent fuel daemon at HH:MM\n' > "$T/probe"
grep -iE "$PAT_A" "$T/probe" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for A"; fail=1; }
grep -E  "$PAT_C" "$T/probe" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for C"; fail=1; }
grep -iE "$PAT_E" "$T/probe" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for E"; fail=1; }
grep -iE "$PAT_F" "$T/probe" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for F"; fail=1; }
grep -F  "$PAT_T" "$T/probe" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for G"; fail=1; }
printf 'x $0 y\n' > "$T/probe-n"
grep -E '\$[0-9]' "$T/probe-n" >/dev/null 2>&1 || { echo "FAIL: self-check missed probe for argument shorthand"; fail=1; }
for probe in 'x 2>/dev/null' 'x 2>"/dev/null"' "x 2>'/dev/null'" 'x &>"/dev/null"' \
  'x >"/dev/null" 2>&1' 'x 2>&-' 'x >&-' 'x || {' 'x || true' 'x || :' 'x || exit 0'; do
  printf '%s\n' "$probe" | grep -qE -- "$PAT_S" \
    || { echo "FAIL: self-check missed silencer probe: $probe"; fail=1; }
done
for probe in 'x >/dev/null' 'x >"/dev/null"' 'x >> "$ROOT/.clutch/session-state"' 'x || exit 1'; do
  printf '%s\n' "$probe" | grep -qE -- "$PAT_S" \
    && { echo "FAIL: self-check flagged allowed form: $probe"; fail=1; }
done

# --- review drops the ops record: an ops session that turns to review stops
# its turn end asking for the beat and the sweep. The one review sh block
# naming .beat runs with @<tag> filled, under sh and zsh -f, against the
# real stop.sh: it asks before and is quiet after; a peer's record stays.
grep -qF 'If this session was an ops session, it is not one now: remove its record, so its turn end stops asking for the beat and the sweep.' "$RV" \
  || { echo "FAIL: review drops ops record -- the prose is gone"; fail=1; }
grep -qF 'Then cancel the recurring tasks in this session'"'"'s own task list whose prompt is exactly `/clutch:beat @<tag>` or `/clutch:ops re-sweep armed`, silently, and only those.' "$RV" \
  || { echo "FAIL: review drops ops record -- the armed beat and sweep are not cancelled"; fail=1; }
grep -qF 'Replace `@<tag>` with the latest `Session tag:` line; with no `Session tag:` line, skip this.' "$RV" \
  || { echo "FAIL: review drops ops record -- a fork must take the latest Session tag line"; fail=1; }
nrb=$(awk '/^```sh/{n++; f=1; b[n] = ""; next} /^```/{f=0} f{b[n] = b[n] $0 "\n"}
  END {k = 0; for (i = 1; i <= n; i++) if (index(b[i], ".beat")) {k++; s = b[i]}
       printf "%s", s > out; print k}' out="$T/rv-raw.sh" "$RV")
if [ "$nrb" != 1 ]; then
  echo "FAIL: review drops ops record -- want exactly one review sh block naming .beat, got $nrb"; fail=1
else
  sed "s/@<tag>/@0123abcd/" "$T/rv-raw.sh" > "$T/rv.sh"
  cmp -s "$T/rv-raw.sh" "$T/rv.sh" && { echo "FAIL: review drops ops record -- no @<tag> to fill in"; fail=1; }
  STOP_IN='{"session_id":"0123abcd-4567-89ab-cdef-0123456789ab","stop_hook_active":false,"session_crons":[]}'
  mkdir -p "$T/plain"
  stop_out() { (cd "$T/plain" && printf '%s' "$STOP_IN" | GIT_CEILING_DIRECTORIES=$T sh "$HERE/../scripts/stop.sh" 2>&1); }
  SHELLS=sh
  command -v zsh >/dev/null 2>&1 && SHELLS="sh zsh"
  for sh in $SHELLS; do
    [ "$sh" = zsh ] && run="zsh -f" || run=sh
    mkdir -p "$HOME/.clutch/watch"
    printf 'last 1\n' > "$HOME/.clutch/watch/0123abcd.beat"
    printf 'last 1\n' > "$HOME/.clutch/watch/89abcdef.beat"
    case $(stop_out) in *'no beat'*) ;; *) echo "FAIL: review drops ops record ($sh) -- the ops record does not ask, the check is vacuous"; fail=1 ;; esac
    OUT=$(cd "$T/plain" && $run "$T/rv.sh" 2>&1)
    [ -z "$OUT" ] && [ ! -e "$HOME/.clutch/watch/0123abcd.beat" ] && [ -f "$HOME/.clutch/watch/89abcdef.beat" ] \
      || { echo "FAIL: review drops ops record ($sh) -- out [$OUT], watch [$(ls "$HOME/.clutch/watch" 2>/dev/null)]"; fail=1; }
    SO=$(stop_out)
    [ -z "$SO" ] || { echo "FAIL: review drops ops record ($sh) -- the turn end still asks: $SO"; fail=1; }
    # No ~/.clutch, or the tag left unfilled: silent, nothing created or removed.
    rm -rf "$HOME/.clutch"
    OUT=$(cd "$T/plain" && $run "$T/rv.sh" 2>&1)
    [ -z "$OUT" ] && [ ! -e "$HOME/.clutch" ] || { echo "FAIL: review drops ops record ($sh) -- no ~/.clutch: out [$OUT]"; fail=1; }
    mkdir -p "$HOME/.clutch/watch"
    printf 'last 1\n' > "$HOME/.clutch/watch/89abcdef.beat"
    OUT=$(cd "$T/plain" && $run "$T/rv-raw.sh" 2>&1)
    [ -z "$OUT" ] && [ -f "$HOME/.clutch/watch/89abcdef.beat" ] || { echo "FAIL: review drops ops record ($sh) -- unfilled tag: out [$OUT]"; fail=1; }
    rm -rf "$HOME/.clutch"
    # The case guard: an empty, dot or slash tag removes nothing outside the
    # session's own record. A mutant without the guard must go red.
    sed 's/case \$T in .* \*) \(.*\) ;; esac$/\1/' "$T/rv-raw.sh" > "$T/rv-mut.sh"
    cmp -s "$T/rv-raw.sh" "$T/rv-mut.sh" && { echo "FAIL: review drops ops record ($sh) -- guard mutant did not change the snippet"; fail=1; }
    for v in snip mut; do
      [ "$v" = snip ] && src="$T/rv-raw.sh" || src="$T/rv-mut.sh"
      lost=
      for tg in '@' '@../x' '@a/b'; do
        mkdir -p "$HOME/.clutch/watch/a"
        for s in "$HOME/.clutch/x.beat" "$HOME/.clutch/watch/.beat" "$HOME/.clutch/watch/a/b.beat"; do printf 'last 1\n' > "$s"; done
        sed "s|@<tag>|$tg|" "$src" > "$T/rv-g.sh"
        (cd "$T/plain" && $run "$T/rv-g.sh" >/dev/null 2>&1)
        for s in "$HOME/.clutch/x.beat" "$HOME/.clutch/watch/.beat" "$HOME/.clutch/watch/a/b.beat"; do [ -f "$s" ] || lost="$lost $tg:$s"; done
      done
      rm -rf "$HOME/.clutch"
      if [ "$v" = snip ]; then
        [ -z "$lost" ] || { echo "FAIL: review drops ops record ($sh) -- the guard let a bad tag remove:$lost"; fail=1; }
      else
        [ -n "$lost" ] || { echo "FAIL: review drops ops record ($sh) -- the guard check is vacuous: the unguarded mutant removed nothing"; fail=1; }
      fi
    done
  done
fi

[ "$fail" -eq 0 ] || exit 1

# --- behavior (guard): a declared espresso gear rides every turn.
mkdir "$T/repo"
git -C "$T/repo" init -q
git -C "$T/repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m seed
mkdir -p "$T/repo/.clutch"

printf 'espresso\n' > "$T/repo/.clutch/tempo"
OUT=$(cd "$T/repo" && sh "$HB" </dev/null); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: heartbeat exited $RC with espresso"; exit 1; }
printf '%s\n' "$OUT" | grep -q 'tempo gear: espresso (tight convergence, one divergent pulse)' \
  || { echo "FAIL: heartbeat missing the espresso tempo line: $OUT"; exit 1; }

# --- behavior (guard, OD-1 B): a declined line never counts as an emission.
printf 'start 100\nbase -\nemit model 101\n' > "$T/repo/.clutch/session-state"
OUT=$(cd "$T/repo" && sh "$HB" </dev/null); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: heartbeat exited $RC with one emission"; exit 1; }
printf '%s\n' "$OUT" | grep -qF 'clutch-budget: 1/2 spent' \
  || { echo "FAIL: heartbeat budget wrong before a declined line: $OUT"; exit 1; }
printf 'declined 889814453\n' >> "$T/repo/.clutch/session-state"
OUT=$(cd "$T/repo" && sh "$HB" </dev/null); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: heartbeat exited $RC with a declined line"; exit 1; }
printf '%s\n' "$OUT" | grep -qF 'clutch-budget: 1/2 spent' \
  || { echo "FAIL: the declined line was counted as an emission: $OUT"; exit 1; }

# --- behavior: a fresh startup with no gear ends on the five-focus ask.
# The anchor under test is staged beside the real prelude.sh (as in ops).
mkdir "$T/scripts"
cp "$A" "$T/scripts/anchor.sh"
cp "$HERE/../scripts/prelude.sh" "$T/scripts/prelude.sh"
rm -f "$T/repo/.clutch/tempo"
OUT=$(cd "$T/repo" && printf '%s' '{"source":"startup"}' | sh "$T/scripts/anchor.sh"); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: anchor exited $RC on startup"; exit 1; }
printf '%s\n' "$OUT" | tail -n 1 | grep -qF 'build, ideate, ops, review, or investigate?' \
  || { echo "FAIL: startup ask does not end on the five focuses: $OUT"; exit 1; }

echo PASS
