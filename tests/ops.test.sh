#!/bin/sh
# Ops as the third focus: grep-pin the ops skill (espresso marker, the
# rituals config home and its error contracts, the read-only sweep, the
# one-loop guardrails, the human checkpoint on outward actions, the no-count
# law), the intent handoff, the tempo and GLOSSARY mentions; then run the
# heartbeat and the anchor in a scratch repo to assert that a declared
# espresso gear rides every turn and silences the session-start ask on
# resume. Same rc-discipline as siblings; the F/G wording gates are mirrored
# locally because de-private.test.sh applies them only to the divergent set.
# Wait loops and the tick: fixed-string pins on the arm, tick and fold prose,
# then the skill's own wait snippet and tick read line run as a round trip.
# The watch skill: fixed-string pins on its tick prose, and its tagged read
# line run as a round trip against the same wait snippet.
set -u
unset CLUTCH_INVESTIGATE ORCA_TERMINAL_HANDLE

HERE=$(cd "$(dirname "$0")" && pwd)
O=${OPS_SKILL:-$HERE/../skills/ops/SKILL.md}
I=${INTENT_SKILL:-$HERE/../skills/intent/SKILL.md}
TP=${TEMPO_SKILL:-$HERE/../skills/tempo/SKILL.md}
G=${GLOSSARY_FILE:-$HERE/../GLOSSARY.md}
R=${README_FILE:-$HERE/../README.md}
HB=${HB_FILE:-$HERE/../scripts/heartbeat.sh}
A=${ANCHOR_SH:-$HERE/../scripts/anchor.sh}
C=${CONST_FILE:-$HERE/../rules/constitution.md}
WS=${WATCH_SKILL:-$HERE/../skills/watch/SKILL.md}
BS=${BEAT_SKILL:-$HERE/../skills/beat/SKILL.md}

fail=0
for f in "$O" "$I" "$TP" "$G" "$R" "$HB" "$A" "$C" "$WS" "$BS"; do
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
# fpin: pin with a fixed string (grep -F), same rc discipline.
fpin() {
  file=$1; label=$2; pat=$3
  grep -qF -- "$pat" "$file"
  rc=$?
  case $rc in
    0) ;;
    1) echo "FAIL: $label -- text not found: $pat"; fail=1 ;;
    *) echo "FAIL: $label -- grep error rc=$rc: $pat"; fail=1 ;;
  esac
}

# --- ops skill: gear, config home, error contracts
pin "$O" "ops: espresso marker write"   '{ printf .%s.n. "espresso" > "\$F"; } 2>/dev/null'
pin "$O" "ops: marker-fail contract"    'only the re-injection is lost'
pin "$O" "ops: hopping is the gait"     'Hopping between loops is the gait'
pin "$O" "ops: config home"             '\.clutch/rituals\.md'
pin "$O" "ops: handoff to setup"        '/clutch:rituals'
pin "$O" "ops: never-scaffold contract" 'Never scaffold a default config'
pin "$O" "ops: state-dir contract"      'offer to continue without state'
pin "$O" "ops: integration-skip"        'say so and skip'
pin "$O" "ops: reachable only"          'only if it is reachable'
pin "$O" "ops: unset-key persist"       'offer to persist the answer'

# --- ops skill: the sweep is one read-only divergent pulse
pin "$O" "ops: sweep reads only"        'The sweep reads; it never writes'
pin "$O" "ops: horizon bound"           'nothing past the next workday'
pin "$O" "ops: sweep runs once"         'reads each reachable tool once'
pin "$O" "ops: not a dashboard"         'not a dashboard'
pin "$O" "ops: lives in the turn"       'lives in the turn'
pin "$O" "ops: situation line cap"      'at most seven lines'

# --- ops skill: guardrails
pin "$O" "ops: one loop at a time"      'One loop at a time'
pin "$O" "ops: never two open"          'Never two loops open at once'
pin "$O" "ops: human checkpoint"        'send on a yes'
pin "$O" "ops: reading is free"         'Reading is free'
pin "$O" "ops: tangent banks"           '/clutch:fomo'
pin "$O" "ops: build leaves ops"        '/clutch:intent build'
pin "$O" "ops: no counts"               'No counts'
pin "$O" "ops: no overdue framing"      'never as overdue'
pin "$O" "ops: re-sweep on request"     'Re-sweep on request only'
fpin "$O" "ops: armed sweep line"       '- `/clutch:ops re-sweep armed` is the line the session'"'"'s armed sweep sends at 08:37, 12:37 and 16:37, after an ops session'"'"'s turn end asks once a day to arm it.'
fpin "$O" "ops: armed sweep own rules"  'It is a read-only sweep with its own rules (see Armed sweep), never a hand-typed re-sweep.'
fpin "$O" "ops: armed sweep only path"  '`/clutch:ops re-sweep` is the only path to a second sweep that acts, and only you type it; the session'"'"'s armed sweep sends `/clutch:ops re-sweep armed`, which only reads, plus the ops view push when it is on (see Armed sweep).'
fpin "$O" "ops: never re-sweep alone"   '- Fire on its own, re-sweep on its own (the session'"'"'s armed sweep is a request that only reads, plus the ops view push), or watch anything in the background'
pin  "$O" "AS section"                  '^### Armed sweep$'
fpin "$O" "AS ops view only write"      '`/clutch:ops re-sweep armed` comes from the session'"'"'s armed sweep, not from you, so it reads and speaks and writes nothing but the ops view record and push when the ops view is on (see Ops view).'
fpin "$O" "AS skips Step 0"             'It skips Step 0: no gear change and no record.'
fpin "$O" "AS outside ops"              'Skip it only when the latest `tempo gear:` line in view names a gear other than espresso: reply with exactly `Not in ops; the sweep skipped.` and nothing else.'
fpin "$O" "AS latest gear line"         'An earlier gear line is context, never a reason to skip.'
fpin "$O" "AS no gear line reads"       'With no gear line in view, run the read-only sweep anyway: it writes nothing but the ops view push, so a read is the safe default.'
fpin "$O" "AS records with the view"    'With `OPS VIEW: on`, it still records and pushes what it read (see Ops view): the one write it makes.'
# The replaced armed-sweep sentences are gone, so no unqualified "writes nothing" stands beside the push.
for old in 'so it reads and speaks and writes nothing.' 'it writes nothing, so a read is the safe default.' 'which only reads (see Armed sweep).' 'a request that only reads), or watch'; do
  [ "$(grep -cF -- "$old" "$O")" = 0 ] || { echo "FAIL: AS ops view -- the old sentence is back: $old"; fail=1; }
done
# The skip never claims a read: no `No change.` and no gear-only skip in the
# Armed sweep section (joined so a wrap cannot hide it).
ASEC=$(awk '/^### Armed sweep$/{f=1;next} /^### /{f=0} f' "$O" | tr -s '[:space:]' ' ')
case $ASEC in *'No change.'*) echo "FAIL: AS skip -- the armed sweep section still says No change."; fail=1 ;; esac
case $ASEC in *"session's gear is not espresso"*) echo "FAIL: AS skip -- still skips on gear alone, with no gear line in view"; fail=1 ;; esac
# An added sentence cannot widen the section: one skip sentence only, no
# moved: write outside the sentence that lists what it skips, no hand-off.
AS_SKIPS='It skips the L2 actions and Auto posts, the day brief and approval window checks and their drafts, the tablet inbox fold, claim and route, and every worklog or wait-loop write, `moved:` lines included.'
n_nio=$(printf '%s\n' "$ASEC" | grep -o 'Not in ops' | wc -l | tr -d ' ')
[ "$n_nio" -le 1 ] || { echo "FAIL: AS skip -- $n_nio Not in ops sentences, want one"; fail=1; }
AS_REST=${ASEC%%"$AS_SKIPS"*}${ASEC#*"$AS_SKIPS"}
case $AS_REST in *'moved:'*) echo "FAIL: AS writes -- a moved: line outside the skip sentence"; fail=1 ;; esac
case $ASEC in *'/clutch:rituals'*) echo "FAIL: AS hand-off -- the armed sweep hands off to /clutch:rituals"; fail=1 ;; esac
fpin "$O" "AS reads only"               'Otherwise it runs Steps 1-4 with reads only: the config read, the Step 2 sweep reads, the tick pass'"'"'s read of each wait loop, then the situation and one smallest move.'
fpin "$O" "AS no writes list"           'It skips the L2 actions and Auto posts, the day brief and approval window checks and their drafts, the tablet inbox fold, claim and route, and every worklog or wait-loop write, `moved:` lines included.'
fpin "$O" "AS no question"              'A missing config, key or state dir gets one line, never a question, a persisted answer or a hand-off.'
fpin "$O" "AS waits for typed"          'What an L2 action or Auto post would do, an L1 draft, and a wait loop that moved, are named in the situation as what waits for a sweep you type.'
# The hand-typed re-sweep keeps its 2.15.0 bullet, word for word.
fpin "$O" "ops: hand re-sweep unchanged" '- `/clutch:ops re-sweep` runs a fresh sweep mid-day with the same bounds and'
# The old claim that the armed sweep sends the hand-typed line is gone.
if tr -s '[:space:]' ' ' < "$O" | grep -qF 'sends this same line'; then
  echo "FAIL: ops: armed sweep -- still says the armed sweep sends the hand-typed line"; fail=1
fi
# README: the armed sweep is described as it runs.
tr -s '[:space:]' ' ' < "$R" | grep -qF 'The armed sweep only reads and speaks, plus the ops view push when it is on: it keeps the session'"'"'s mode, and the actions and posts your delegation policy pre-approves wait for a sweep you type.' \
  || { echo "FAIL: README: armed sweep -- the read-only, mode-keeping sentence is missing"; fail=1; }
if tr -s '[:space:]' ' ' < "$R" | grep -qF 'the same read-only sweep you can ask for'; then
  echo "FAIL: README: armed sweep -- still calls it the same sweep you can ask for"; fail=1
fi
# Only the armed sweep is allowed: no other armed or timed ops path. Joined
# first so a wrapped "armed" cannot hide; the armed sweep's own prompt is
# dropped, then every armed word but armed beat, watch or sweep fails.
OARM=$(tr -s '[:space:]' ' ' < "$O" | sed 's/re-sweep armed//g' | grep -oiE 'armed[^a-z]*[a-z]*' | grep -viE '^armed (beat|watch|sweep)$')
[ -z "$OARM" ] || { echo "FAIL: ops: armed sweep only -- another armed path in ops: $(printf '%s' "$OARM" | head -2 | tr '\n' ' ')"; fail=1; }
pin "$O" "ops: one smallest move"       'one loop that closes in one sitting'
pin "$O" "ops: fires when fired"        'Nothing here runs on its own'
pin "$O" "ops: eod owns the close"      '/clutch:eod'
pin "$O" "ops: description trigger"     'hands off after an "ops" answer'

# --- ops skill: the sweep reads the worklog window; a closed loop logs one line
pin "$O" "ops: worklog window read"     'clutch_worklog_window'
pin "$O" "ops: claims never proposed"   'never propose them'
pin "$O" "ops: explicit ask wins"       "the user's explicit ask wins over any claim"
pin "$O" "ops: empty read goes on"      'means no peer context'
pin "$O" "ops: not loaded as a plugin"  '`/scripts/prelude\.sh` not-found error means clutch is not loaded as a plugin'
pin "$O" "ops: say so once"             'say so once and go on'
# Paired with the positive pin above: a failed read no longer passes as no peer context.
nfr=$(grep -c 'failed read means' "$O")
[ "$nfr" = 0 ] || { echo "FAIL: ops -- still says 'failed read means' ($nfr hit)"; fail=1; }
pin "$O" "ops: closed loop logs"        'A closed loop logs one line'
pin "$O" "ops: snippet speaks on MISS"  'silently; speak on MISS or an error'
pin "$O" "ops: only write"              'the only thing a closed loop writes'
fpin "$O" "ops: sweep writes only L2"  'the sweep itself still writes nothing beyond its L2 and Auto lines'
fpin "$O" "ops: sweep bound L2 exception" '- The sweep reads; it never writes to any integration; L2 actions and Auto posts run after the reads (see Delegation), and so does the ops view push (see Ops view).'
# The sweep's worklog read carries the ops view gate tail; the gate sentence explains it.
fpin "$O" "OV sweep read line"          'sh -c '"'"'. "${CLAUDE_PLUGIN_ROOT}/scripts/prelude.sh" && clutch_worklog_window; R=$?; [ ! -f "$HOME/.clutch/opsview.json" ] || echo "OPS VIEW: on"; exit $R'"'"
fpin "$O" "OV gate sentence"            'A last line `OPS VIEW: on` says the ops view is on: it is never a move, a wait or a worklog line, and output that holds only that line is empty output.'
fpin "$O" "OV sweep records"            'With `OPS VIEW: on`, record and push what the sweep read (see Ops view).'
fpin "$O" "OV Step 3 writes"            "except the tick pass's \`moved:\` lines, the ops view record and push when it is on (see Ops view), and the L2 and Auto lines (see Delegation) and the tablet inbox items (see Tablet inbox); the rest"
# Paired with the two pins above: neither write ban stands without its L2 exception.
nsw=$(grep -cF -e 'the sweep itself still writes nothing.' -e 'it never writes to any integration.' "$O")
[ "$nsw" = 0 ] || { echo "FAIL: ops -- a sweep write ban lacks its L2 exception ($nsw hit)"; fail=1; }
# The old unqualified Step 3 ban cannot come back beside the tick pass's write.
nwa=$(grep -c 'is written anywhere;' "$O")
[ "$nwa" = 0 ] || { echo "FAIL: ops -- still says 'is written anywhere;' ($nwa hit)"; fail=1; }

# --- ops skill: wait loops, the tick, the sweep's tick pass
fpin "$O" "ops: tick argument hint"     'argument-hint: "[re-sweep|re-sweep armed|tick]"'
fpin "$O" "ops: tick trigger"           '"re-sweep", "tick")'
fpin "$O" "tick: on request only"       'A tick happens on request only'
fpin "$O" "tick: skips Steps 0-4"       'A tick skips Steps 0-4: no gear, no config read, no sweep.'
fpin "$O" "sweep: one tick pass"        'Run one tick pass'
fpin "$O" "sweep: unmoved unmentioned"  'A loop that did not move stays unmentioned'
fpin "$O" "sweep: one read per loop"    'it reads each wait loop once'
fpin "$O" "sweep: window read once"     'Read the worklog window in the same pulse, once'
fpin "$O" "sweep: tick pass own read"   'the tick pass reads the wait loops with its own line'
fpin "$O" "sweep: tick pass writes"     "except the tick pass's \`moved:\` lines"
fpin "$O" "wait: never listed in session" 'Wait loops are never listed or counted in the session, at the close or anywhere.'
fpin "$O" "arm: clause"                 "(I'll hold this as an open loop)"
fpin "$O" "arm: opt-out"                "send, don't watch"
fpin "$O" "arm: replaces moved, MISS"   "instead of its \`moved:\` line; speak on MISS or an error"
fpin "$O" "arm: failed action"          'A failed action holds nothing'
fpin "$O" "arm: one token each"         'one token each, no spaces'
fpin "$O" "arm: escape rule"            "Escape ' as '\\''."
fpin "$O" "close: tick pass included"   "the sweep's tick pass included"
fpin "$O" "tick: reads and writes"      'A tick reads only the wait loops, once each, and writes only their `moved:` lines.'
fpin "$O" "tick: record, then speak"    'A loop that moved: append its `moved:` line first (record, then speak)'
fpin "$O" "tick: silent when unmoved"   'When nothing moved, a tick prints nothing.'
fpin "$O" "tick: unreachable tool"      'A tool that is not reachable gets one line naming it, and that loop stays open.'
fpin "$O" "tick: never re-arms"         'A tick never re-arms a loop, never names one that did not move, and never says how long anything has waited.'
fpin "$O" "tick: unreadable loops"      'Any other exit status means the wait loops are unreadable'
fpin "$O" "tick: bounded line read"     'cut -c1-300'
fpin "$O" "tick: rc 1 with stderr"      'Exit status 1 with error text on stderr means the same: the wait loops are unreadable.'
fpin "$O" "tick: ref its own token"     'as its own token followed by a space'

# --- delegation: the policy sections, the levels, the approval window
fpin "$O" "deleg: never ask for them"   'Neither is a missing key: never ask for them.'
nak=$(grep -c 'Ops adds no keys of its own' "$O")
[ "$nak" = 0 ] || { echo "FAIL: ops -- still says 'Ops adds no keys of its own' ($nak hit)"; fail=1; }
fpin "$O" "deleg: classify after reads" 'Then classify what the sweep read (see Delegation).'
fpin "$O" "deleg: L2 lines written"     'and the L2 and Auto lines (see Delegation)'
fpin "$O" "deleg: one exception"        'An L2 action or Auto post your delegation policy lists is the one exception (see Delegation).'
fpin "$O" "deleg: L3 untouchable"       'L3 is untouchable: a production change, a direct send, a merge or a delete always waits for a yes'
# Paired with the direct-send pins: the old "send to anyone" wording is gone everywhere it lived.
for f in "$O" "$C" "$R"; do
  nsa=$(tr -s '[:space:]' ' ' < "$f" | grep -c 'send to anyone')
  [ "$nsa" = 0 ] || { echo "FAIL: $f -- still says 'send to anyone'"; fail=1; }
done
pin  "$O" "deleg: section"              '^### Delegation$'
fpin "$O" "deleg: absent is S1"         'With no `### Delegation` section, nothing here applies and every outward action waits for a yes.'
fpin "$O" "deleg: classify inbound"     'Classify every inbound item the sweep reads against the policy:'
fpin "$O" "deleg: L3 line"              '- L3: the yes gate, exactly as in Step 5.'
fpin "$O" "deleg: L2 log text"          'text `L2: <what was done>`'
fpin "$O" "deleg: L1 waits"             'any other draft waits for the next approval window, unmentioned until then'
fpin "$O" "deleg: L0 line"              '- L0: one line, only when it touches the critical path.'
fpin "$O" "deleg: Noise line"           '- Noise: never shown.'
fpin "$O" "deleg: critical path"        'The critical path is today'"'"'s focuses and the steps under the focus file'"'"'s `## Critical path`.'
ncp=$(grep -cF 'The critical path is today'"'"'s focuses from the focus file.' "$O")
[ "$ncp" = 0 ] || { echo "FAIL: ops -- still says the critical path is only today's focuses ($ncp hit)"; fail=1; }
nwh=$(grep -cF 'or today'"'"'s focuses when it has none' "$O")
[ "$nwh" = 0 ] || { echo "FAIL: ops -- a critical path still drops today's focuses ($nwh hit)"; fail=1; }
# --- the day brief: the first sweep of a day opens with it, from `## Critical path`
fpin "$O" "brief: gated on a path"      'When today'"'"'s focus file has a `## Critical path`, check the day brief once'
fpin "$O" "brief: due is first sweep"   '`due` means this is the first sweep today'
fpin "$O" "brief: silent otherwise"     'with nothing said about a brief'
fpin "$O" "brief: leads the situation"  'The brief leads the situation: what moved, the L2 and Auto lines and the L0 lines still follow, inside the same seven lines.'
nbw=$(grep -c 'meetings or wait loops that touch a step' "$O")
[ "$nbw" = 0 ] || { echo "FAIL: ops -- the brief still lists wait loops ($nbw hit)"; fail=1; }
fpin "$O" "brief: the move"             'its move (the first step neither done nor blocked)'
fpin "$O" "brief: never late"           'never calls anything late'
fpin "$O" "window: empty due is silent" 'A due window with nothing to draft says nothing either.'
fpin "$R" "readme: brief sentence"      'A `## Critical path` in your focus file makes the first sweep of the day open with a brief.'
fpin "$O" "deleg: unnamed is L3"        'Anything the policy does not name is L3.'
# Paired with the pin above: the done-it-once rule is an authoring rule in rituals, never a run-time check.
ndo=$(grep -cF 'any action you have not done yourself at least once' "$O")
[ "$ndo" = 0 ] || { echo "FAIL: ops -- still checks 'done yourself at least once' at run time ($ndo hit)"; fail=1; }
fpin "$O" "deleg: L1 deadline shows"    'An L1 item whose deadline falls before the next approval window touches the critical path, so its draft shows now.'
fpin "$O" "deleg: no focuses L0"        'With no focuses set, each L0 item shows as one line instead of being hidden.'
fpin "$O" "window: draft wait loop"     'An approved window draft that awaits a reply or a state change is held as a wait loop, as in Step 5.'
fpin "$O" "deleg: strictness order"     'When an item matches two levels, the stricter one wins, in this order: L3, L1, L0, Noise, Auto/L2.'
fpin "$O" "deleg: L2 only match"        'An item runs at L2 or Auto only when that level is its only match.'
fpin "$O" "deleg: send is L3"           'A direct send is any message, email, channel post, thread reply or comment a person receives, except an Auto post as its policy line describes; no policy line makes one L2.'
fpin "$O" "deleg: Auto and L2 tie is L3" 'An item that matches both Auto and L2 is L3.'
fpin "$O" "auto: level line"            '- Auto: post into a channel the policy names as automated, an intake queue'
fpin "$O" "auto: log text"              'text `Auto: <what was posted where>`'
fpin "$O" "auto: held as wait loop"     'An Auto post of an item that awaits a review or a reply is also held as a wait loop, with the Step 5 snippet.'
fpin "$O" "auto: mention is direct"     'An @-mention in an Auto post makes it a direct send, so L3, unless its policy line names the person mentioned.'
fpin "$O" "auto: unnamed channel L3"    'A channel the policy does not name stays L3.'
fpin "$O" "auto: sweep reads channel"   "The sweep reads each Auto channel the policy names once, looking back 5 days, for the item's link in any message there whoever posted it, and never posts an item already there nor proposes a direct ask for one."
fpin "$O" "auto: worklog blocks repost" 'An open `wait:` line or a `moved: Auto:` line for the same item also blocks a new post.'
fpin "$O" "auto: failed read is L3"     'An Auto channel read that fails or cannot be read holds every item it covers at L3, named in one line.'
fpin "$O" "auto: exact channel match"   'Auto posts only to a channel whose name matches the policy line exactly and resolves to one channel; a near match, more than one match, no match or a DM is L3, named in one line.'
fpin "$O" "auto: unconfirmed state L3"  'A state the line names that ops cannot confirm (for example ready while checks are pending, failing or unreadable, or a draft PR) holds the item at L3.'
fpin "$O" "auto: named as what moved"   'text `Auto: <what was posted where>`, and name it once as what moved.'
fpin "$O" "auto: sweep reads own items" 'For each Auto line, also read your own items it covers (for example your open PRs).'
OJ=$(tr -s '[:space:]' ' ' < "$O")
for old in 'A send is any message' \
  'A direct send is any message, email, thread reply or comment' \
  'once, for your own items, so it never proposes' \
  'An L2 action that rests on a link,' \
  'reads the link first and acts only when it holds'; do
  case $OJ in *"$old"*) echo "FAIL: ops -- replaced wording is back: $old"; fail=1 ;; esac
done
fpin "$O" "deleg: link read first"      'An L2 action or Auto post that rests on a link or a state, such as a ticket linked to a PR you authored, reads it first and acts only when it holds.'
fpin "$O" "deleg: failed L2"            'A failed L2 action or Auto post gets one line naming it; it logs nothing and is not retried.'
fpin "$O" "deleg: L2 after reads"       "L2 actions and Auto posts run after the sweep's reads end, never inside them."
fpin "$O" "window: once per sweep"      'Check the approval window once per sweep, after the situation:'
fpin "$O" "window: one screen"          'approved with one yes or "all but N"'
fpin "$O" "window: empty or error"      'Empty output or an error: no window is due; say nothing about drafts.'
fpin "$O" "window: no stored queue"     'No draft is kept between windows: each window reads fresh, so there is no pending list.'
fpin "$O" "window: after situation"     'In the sweep, the window screen follows the situation, and approving it is the one smallest move.'
fpin "$O" "window: not in a tick"       'A tick never runs the window.'
fpin "$O" "deleg: does-not send"        '- Send anything without a yes, or write to any integration without one beyond the L2 actions and Auto posts your policy lists and the ops view push (see Ops view)'
fpin "$O" "ops: no in-session list"     '- Produce a dashboard, a report, or a list for later in the session (the ops view is the user'"'"'s own page; see Ops view)'
nwi=$(grep -c 'Write to any integration, or send anything, without a yes' "$O")
[ "$nwi" = 0 ] || { echo "FAIL: ops -- still has the old does-not send line ($nwi hit)"; fail=1; }

# --- constitution: the Delegation section, paid for by four repeats removed
fpin "$C" "const: delegation heading"   '## Delegation'
fpin "$C" "const: L2 from policy"       'an L2 item in their policy'
fpin "$C" "const: L2 logs, nothing else" 'runs without a yes and logs one moved: L2: line. Nothing else is L2: a'
fpin "$C" "const: L3 always waits"      'production change, a direct send (not an Auto post in that turn), a merge'
case $(tr -s '[:space:]' ' ' < "$C") in *'not an Auto channel post'*) echo "FAIL: const -- the unscoped Auto clause is back"; fail=1 ;; esac
fpin "$C" "const: whatever the policy"  'whatever the policy says.'
fpin "$C" "const: merged no-count"      'Never count missed days, streaks, staleness, or'
fpin "$C" "const: primary-thing lead-in" 'Match on the primary thing the user is'
nrp=$(grep -c 'Route on the primary thing' "$C")
[ "$nrp" = 0 ] || { echo "FAIL: constitution -- the duplicate 'Route on the primary thing' rule is back ($nrp hit)"; fail=1; }

# --- README: delegation in one paragraph
fpin "$R" "README: delegation policy"   'With a `### Delegation` policy in `~/.clutch/rituals.md`, ops sorts what it reads'
fpin "$R" "README: L2 chore"            'L2 does a chore you listed and logs it'
fpin "$R" "README: L3 waits"            'always waits for a yes'
fpin "$R" "README: Auto channels"       'An `- Auto:` line names an intake channel'
fpin "$R" "README: window opens"        'which opens on your next sweep'
# --- merge list: the one merge without a yes is the watch's or the beat's
# merge pass of the user's approved, clean PR in a listed repo; every other
# merge, and every other L3 action, still waits for a yes.
fpin "$C" "const: merge exception"      '(not the merge pass of their approved, clean PR in a merge-list repo) or a delete waits for a'
nom=$(tr -s '[:space:]' ' ' < "$C" | grep -c 'a merge or a delete waits')
[ "$nom" = 0 ] || { echo "FAIL: const: old merge text gone -- 'a merge or a delete waits' is still there"; fail=1; }
fpin "$O" "ops: merge pass only"        'The one merge without a yes is the watch'"'"'s or the beat'"'"'s merge pass, of your clean PR, approved or listed `no-review`, in a repo your `### Merge` list names; ops itself never merges without a yes.'
fpin "$O" "ops: merge list section"     'An optional `### Merge` list under `## Ops` names the repos the watch and the beat merge your clean PRs in, approved or listed `no-review` (see Step 5); ops never reads it, and it is not a missing key either.'
fpin "$R" "README: merge exception"     'Merges of your own clean PRs, approved or listed `no-review`, in a repo your `### Merge` list names are the one exception: the watch and the beat merge them (see below).'
fpin "$R" "README: merge reads list"    'Their merge pass, `scripts/merge.sh`, also reads the `### Merge` list in `~/.clutch/rituals.md`.'
fpin "$R" "README: merge.failed marker" '`<tag>.woke`, `<tag>.polled` and `merge.failed` are the only things sessions write'
fpin "$R" "README: merge network"       '`scripts/merge.sh`, the merge pass the watch and the beat run, calls `gh` and nothing else, and merges only PRs in the repos your `### Merge` list names.'
fpin "$R" "README: merge allow rule"    '`Bash(sh */clutch/*/scripts/merge.sh*)` lets merges run without the shell'"'"'s ask; leave it out and each merge pass asks you first.'
fpin "$R" "README: merge options"       'A `### Merge` entry may add `no-review`, your standing approval of your own PRs in that repo into a branch with no review rule, and `base=<branch>`, a branch it also merges into beside the default.'
fpin "$R" "README: no-review off"      'Take `no-review` off when anyone else gets write access; options from every line for a repo count, and a misspelled or unknown option word is read as a note and changes nothing.'
# The handoff path: /clutch:intent ops must be able to invoke the skill, so
# model invocation stays enabled (negative pin).
if grep -q 'disable-model-invocation: true' "$O"; then
  echo "FAIL: ops skill disables model invocation -- the handoff path is dead"
  fail=1
fi

# --- intent: the ops form and its handoff
pin "$I" "intent: ops form"            '/clutch:intent ops'
pin "$I" "intent: ops handoff"         'run /clutch:ops'
pin "$I" "intent: five focuses"        'Five focuses exist'

# --- tempo, GLOSSARY, README: ops is named where the gears are
pin "$TP" "tempo: ops drives espresso" 'ops drives espresso'
pin "$TP" "tempo: ops names its gear"  '/clutch:ops. engages espresso'
pin "$G"  "GLOSSARY: ops in Intent"    'Ops engages espresso'
pin "$R"  "README: ops command"        '/clutch:ops'
pin "$R"  "README: five-way ask"       'build, ideate, ops, review, or investigate?'
fpin "$R" "README: wait bullet"        'In ops, an action you approve that awaits a reply logs a `wait:` line'
fpin "$R" "README: watch code span"    '`watch <thing>`'
fpin "$R" "README: closing ref"        'A later `moved:` line that starts with the same ref closes it.'
fpin "$R" "README: three verbs"      '`on:` claim or `wait:` loop'
# The stop hook blocks the model, not the user: the README says the session
# is told to arm a watch, once per new wait and once more after its silent
# check ends (the stale .poll restart), never that the user is asked.
fpin "$R" "README: told once per wait"  'is told to arm a watch once per new wait, and once more after its silent check ends'
fpin "$R" "README: young-death limit"  'A silent check that ends within 10 minutes of its start, before any wake, leaves those waits unwatched until a new wait is logged; it is not asked for again.'
fpin "$R" "README: unreadable wake"     'or gh failed on one 3 reads in a row (`unreadable`)'
fpin "$R" "README: poll off"            '`CLUTCH_POLL=off` keeps the 10-minute watch for every kind.'
fpin "$R" "README: poll allow rule"     '`Bash(sh */clutch/*/scripts/poll.sh*)`'
fpin "$R" "README: poll network"        '`scripts/poll.sh`, the silent check a session starts in the background while it holds PR waits or is an ops session, calls `gh`, and `scripts/merge.sh --ready` for a PR in a repo your `### Merge` list names, and nothing else.'
fpin "$R" "README: mergeable wake"      'became ready to merge in a repo your `### Merge` list names (`mergeable`),'
fpin "$R" "README: watch merges"        'Each watch tick also merges the clean PRs among its waits in those repos, approved or listed `no-review`, with a merge commit.'
fpin "$R" "README: beat cadence"        '  `/clutch:beat @<tag>`, at most once an hour from 08:00 to 20:59, when another session logged a move, or sooner for a PR it can merge.'
if grep -qF 'only when another' "$R"; then echo "FAIL: README beat bullet still says only when another session logged a move"; fail=1; fi
fpin "$R" "README: beat merges"         'The beat also merges your clean PRs, approved or listed `no-review`, in a repo your `### Merge` list names for waits no live silent check reads, before its read, and its silent check wakes it for one sooner than the hour.'
if grep -qE 'asked once to arm|one ask to arm' "$R"; then
  echo "FAIL: README says the user is asked to arm a watch"; fail=1
fi
fpin "$R" "README: tick sentence"      '`/clutch:ops tick` checks only those waits, on request, and speaks only when one moved.'

# --- ops: tagged waits, and the pointer to the watch's own tick
fpin "$O" "ops: wait text tag"          'With a `Session tag:` line, `<text>` starts with the tag of the latest one, such as `@0123abcd Or'"'"'s review`.'
fpin "$O" "ops: watch pointer"          'A session'"'"'s armed watch does not send a tick: it sends `/clutch:watch @<tag>`, which reads only the waits that tag owns.'

# --- watch skill: the armed watch's tick
fpin "$WS" "W1 trigger"                 'Use ONLY when the prompt is `/clutch:watch @<tag>`'
# W1b: a silent check's wake arrives as a background task's output, not a prompt.
fpin "$WS" "W1b wake trigger"           'or when a silent check'"'"'s output, which arrives when a background task ends, holds the line `Run /clutch:watch @<tag> for the moved waits.`'
# A fire only runs skills the model may invoke, so model invocation stays on.
if grep -qiE '^disable-model-invocation:[[:space:]]*["'"'"']?true' "$WS"; then
  echo "FAIL: W2 watch skill disables model invocation -- its fires never run"
  fail=1
fi
fpin "$WS" "W3 delete on empty read"    'Exit status 0 with empty output, or exit status 1 with no error text, means no wait is left: delete the recurring task whose prompt is `/clutch:watch @<tag>` and say so in one line.'
fpin "$WS" "W4 keep on bad read"        'Any other outcome, error text included, keeps the watch: say once that the waits cannot be read, and stay silent about it on later ticks.'
fpin "$WS" "W5 not the user, not a bot" 'A review, comment, reply or message from the user or a bot does not count, except a review that requests changes, which counts from anyone but the user. A bot review whose text starts "Needs changes" requests changes too, even when GitHub marks it a comment.'
fpin "$WS" "W5b gh read updatedAt"      '`gh pr view <number> --repo <owner>/<repo> --json state,reviews,comments,updatedAt`'
fpin "$WS" "W5c gh re-held baseline"    "the re-held baseline is that PR's \`updatedAt\` from the same read."
fpin "$WS" "W5d linear movement"        '- linear: an `updatedAt` newer than the baseline with a different state, or a comment newer than the baseline.'
fpin "$WS" "W5e tagged moved text"      'verb `moved:` and text `<kind>:<ref> @<tag> <what moved>`.'
fpin "$WS" "W6 own standing rules"      "Then act on it by the session's own standing rules, such as a fix loop on changes requested or the bookkeeping after a merge."
fpin "$WS" "W7 outward waits for yes"   'An outward action still waits for its usual yes.'
fpin "$WS" "W8 fixed line when unmoved" 'When nothing moved, reply with exactly `No change.` and nothing more: an empty reply gets prompted for one.'
fpin "$WS" "W8b no non-movement talk" "Never mention activity that does not count as movement, such as a bot's review or comment."
fpin "$WS" "W9 no gear change"          'It sets no gear, no focus and no mode: the session keeps the rules it had.'
fpin "$WS" "W10 no counts"              'Never count waits, never say how long anything has waited, and never name a wait that did not move.'
nws_l=$(grep -c '' "$WS")
[ "$nws_l" -lt 60 ] || { echo "FAIL: W11 watch skill is $nws_l lines, want under 60"; fail=1; }
fpin "$WS" "W12 re-hold open thing"     'If the thing is still open after the move, such as approved, commented or changes requested, append a fresh `wait:` line right after that `moved:` line, with the same snippet and text `<kind>:<ref> <new baseline> @<tag> <text>`: the same ref, the new baseline and the same `@<tag>`, so a later merge stays watched.'
fpin "$WS" "W13 merged not held"        'A thing that merged or closed is not held again.'
# W-poll: the silent check's wake runs one tick; its wake reasons include unreadable.
fpin "$WS" "W-poll wake"                'A wake from the session'"'"'s silent check holds `Run /clutch:watch @<tag> for the moved waits.` after one `<ref> <what>` line per wait, `<what>` being `merged`, `closed`, `review <STATE>`, `comment`, `unreadable` (gh failed on it 3 reads in a row) or `mergeable` (approved, or listed `no-review`, and clean, in a repo the `### Merge` list names): run this skill once for that tag, reading every owned wait as above.'
fpin "$WS" "W-poll no task"             'On a wake where no wait is left and there is no recurring task, say so in one line and delete nothing.'
fpin "$WS" "W-poll ended"               'The silent check'"'"'s ended line, `The silent check for @<tag> ended; end the turn.`, needs no reply beyond ending the turn.'

# --- ops: the beat record in Step 0, and the pointer to the beat
fpin "$O" "ops: beat record"            'Then record this session as an ops session, so its turn end asks once a day for the beat (`/clutch:beat`) and the sweep (`/clutch:ops re-sweep armed`).'
fpin "$O" "ops: beat record tag"        'Replace `@<tag>` with the latest `Session tag:` line; with no `Session tag:` line, skip this. Silent on any failure:'
fpin "$O" "ops: beat record snippet"    'T='"'"'@<tag>'"'"'; case $T in '"'"''"'"' | @ | *[./]*) ;; *) F="$HOME/.clutch/watch/${T#@}.beat"; [ "${CLUTCH_BEAT:-}" = off ] || [ ! -d "$HOME/.clutch" ] || [ -e "$F" ] || { mkdir -p "$HOME/.clutch/watch" && printf '"'"'last %s\n'"'"' "$(date +%s)" > "$F"; } 2>/dev/null ;; esac'

# --- M2: one tag rule. Every skill takes the latest Session tag line (a fork
# holds two); none says "from the session start" (joined, so a wrap cannot hide).
for sk in ops review investigate intent tempo ideate status sprint; do
  fpin "$HERE/../skills/$sk/SKILL.md" "M2 latest tag ($sk)" 'Replace `@<tag>` with the latest `Session tag:` line; with no `Session tag:` line,'
done
for sk in "$HERE"/../skills/*/SKILL.md "$HERE"/../rules/*.md; do
  case $(tr -s '[:space:]' ' ' < "$sk") in
    *'from the session start'* | *'session start gave'*) echo "FAIL: M2 old tag rule -- $sk still takes the Session tag from the session start"; fail=1 ;;
  esac
done

# --- M1: the armed sweep checks the session's ops record before it reads.
AS_CHECK='sh -c '"'"'. "${CLAUDE_PLUGIN_ROOT}/scripts/prelude.sh" && clutch_ops_record "@<tag>"'"'"
fpin "$O" "AS self-check intro"         'First check the session'"'"'s ops record. Replace `@<tag>` with the latest `Session tag:` line; with no `Session tag:` line, skip the check:'
fpin "$O" "AS self-check line"          "$AS_CHECK"
fpin "$O" "AS self-check gone"          'Exit status 1 with no error text means the record is gone: cancel the recurring task in this session'"'"'s own task list whose prompt is exactly `/clutch:ops re-sweep armed`, reply with exactly `Not an ops session now; the sweep stopped.` and write nothing.'
fpin "$O" "AS self-check other"         'Any other outcome goes on below; the check never writes.'
case $ASEC in *'Not an ops session now; the sweep stopped.'*'Skip it only when the latest `tempo gear:` line'*) ;;
  *) echo "FAIL: AS self-check -- the record check does not come before the gear skip"; fail=1 ;; esac
fpin "$O" "ops: beat pointer"           'An ops session'"'"'s beat does not send a tick either: it sends `/clutch:beat @<tag>`, which reads what other sessions moved and the waits no session'"'"'s tag owns.'

# --- beat skill: one beat of an ops session
fpin "$BS" "BT0 name"                   'name: beat'
fpin "$BS" "BT0 description"            'description: Run one beat of an ops session. Read the moves other sessions logged since the last beat and the waits no session'"'"'s tag owns, reply `No change.` when nothing moved, and name what moved with one smallest move.'
fpin "$BS" "BT1 trigger"                'when_to_use: Use ONLY when the prompt is `/clutch:beat @<tag>`, the line an ops session'"'"'s armed beat sends, or when a silent check'"'"'s output, which arrives when a background task ends, holds the line `Run /clutch:beat @<tag>.` Any other mention of a beat or a check-in is not a trigger.'
fpin "$BS" "BT0 argument"               'argument-hint: "@<tag>"'
# A fire only runs skills the model may invoke, so model invocation stays on.
if grep -qiE '^disable-model-invocation:[[:space:]]*["'"'"']?true' "$BS"; then
  echo "FAIL: BT2 beat skill disables model invocation -- its fires never run"
  fail=1
fi
fpin "$BS" "BT3 what sends it"          '`/clutch:beat @<tag>` is the line an ops session'"'"'s armed beat runs: the session'"'"'s silent check prints it at most once an hour from 08:00 to 20:59 when another session moved, or sooner when a PR wait no live silent check reads can merge, and an older hourly task sends it.'
fpin "$BS" "BT3 wake"                   'A wake from the session'"'"'s silent check holds `Run /clutch:beat @<tag>.`, alone or after the watch'"'"'s lines: run this skill once for that tag.'
fpin "$BS" "BT4 no gear"                'It sets no gear, no focus and no mode: the session keeps the rules it had.'
fpin "$BS" "BT4b not a sweep"           'It is not a sweep or a tick: no sweep, and no config read beyond the `### Merge` list its merge pass checks.'
fpin "$BS" "BT5 read line"              'sh -c '"'"'. "${CLAUDE_PLUGIN_ROOT}/scripts/prelude.sh" && L=$(clutch_beat_window "@<tag>") || exit; [ -z "$L" ] || printf "%s\n" "$L" | LC_ALL=C cut -c1-300; R=$?; [ ! -f "$HOME/.clutch/opsview.json" ] || echo "OPS VIEW: on"; exit $R'"'"
fpin "$BS" "BT-OV beat line"            'A last line `OPS VIEW: on` is never a move, a wait or a worklog line, and output that holds only it is empty output; with it, after any `moved:` lines and before the reply, run the ops view push once: the steps between the `<!-- opsview push -->` markers in the ops skill'"'"'s `### Ops view`, which, when not in view, you find by those markers under the plugin'"'"'s skills folder.'
fpin "$BS" "BT6 line shapes"            'Each line is a wait no session'"'"'s tag owns, `<epoch> <repo> wait: <kind>:<ref> <baseline> <text>`, or a move another session logged since the last beat, `<epoch> <repo> moved: <text>`.'
fpin "$BS" "BT6b read is for the reply" 'Unlike the session-start Worklog block, the beat'"'"'s read is for the reply: name a peer'"'"'s `moved:` line.'
fpin "$BS" "BT7 nothing to read"        'Exit status 0 with empty output, or exit status 1 with no error text, means nothing to read: reply `No change.`'
fpin "$BS" "BT8 cannot read once"       'Any other outcome, error text included: say once that the beat cannot read the worklog, and stay silent about it on later beats.'
fpin "$BS" "BT9 moved already"          'A `moved:` line already moved: name it, never read its thing again.'
fpin "$BS" "BT9b skip own lines"        'Skip a `moved:` line this session wrote itself, such as a loop it closed or a wait an earlier beat closed.'
fpin "$BS" "BT10 slack"                 '- slack: replies in the thread newer than the baseline ts, from someone other than the user.'
fpin "$BS" "BT10 gh"                    '- gh: `gh pr view <number> --repo <owner>/<repo> --json state,reviewDecision,updatedAt`; a changed state or review decision, or `updatedAt` newer than the baseline.'
fpin "$BS" "BT10 linear"                '- linear: `updatedAt` newer than the baseline, or a new comment.'
fpin "$BS" "BT10 gmail"                 '- gmail: a message in the thread newer than the baseline id.'
fpin "$BS" "BT10 ld"                    '- ld: a flag version other than the baseline.'
fpin "$BS" "BT10 dd"                    '- dd: a monitor state other than the baseline.'
fpin "$BS" "BT-moved-untagged"          'A wait that moved: append its `moved:` line first, with the constitution'"'"'s worklog snippet, verb `moved:` and text `<kind>:<ref> <what moved>`. Copy the ref exactly from its `wait:` line, as its own token followed by a space, with no tag after it.'
if grep -qF '<kind>:<ref> @<tag>' "$BS"; then
  echo "FAIL: BT-moved-untagged -- the beat skill writes a tagged moved: or wait: text"; fail=1
fi
fpin "$BS" "BT11 never held, stays"     'A beat never holds a wait again and never removes itself while its ops record is there: it ends with the session.'
# --- M1: the beat checks the session's ops record before its read.
fpin "$BS" "BT-self-check intro"        'First check that this session is still an ops session, `@<tag>` replaced by the argument:'
fpin "$BS" "BT-self-check line"         "$AS_CHECK"
fpin "$BS" "BT-self-check gone"         'Exit status 1 with no error text means its ops record is gone: cancel the recurring task in this session'"'"'s own task list whose prompt is exactly `/clutch:beat @<tag>`, reply with exactly `Not an ops session now; the beat stopped.` and write nothing.'
fpin "$BS" "BT-self-check other"        'Any other outcome goes on to the read; the check never writes.'
BSJ=$(tr -s '[:space:]' ' ' < "$BS")
case $BSJ in *'clutch_ops_record'*'clutch_beat_window'*) ;; *) echo "FAIL: BT-self-check -- the record check does not come before the read"; fail=1 ;; esac
case $BSJ in *'never removes itself: it ends'*) echo "FAIL: BT11 -- the beat still says it never removes itself, record or not"; fail=1 ;; esac
fpin "$BS" "BT12 reply shape"           'Then reply in at most two lines, plus the drift line when it applies: what moved, naming at most two movements, the ones nearest the day'"'"'s work, and one smallest move. An outward action waits for its usual yes.'
fpin "$BS" "BT13 fixed line"            'When nothing moved, reply with exactly `No change.` and nothing more: an empty reply gets prompted for one.'
fpin "$BS" "BT14 invited"               'The reply answers the beat'"'"'s prompt, so it is not an uninvited line.'
fpin "$BS" "BT15 unreachable"           'A tool that is not reachable keeps its wait open: name it once, then stay silent about it.'
fpin "$BS" "BT16 no counts"             'Never count, never say how long anything has waited, and never name something that did not move.'
fpin "$BS" "BT17 drift line"            'When what moved sits off the day'"'"'s focuses, one more line names what moved and the focus it sits beside, such as `<what moved> sits beside <focus>.` When what moved converges with the focuses, nothing more.'
fpin "$BS" "BT17 focuses in view"       'The focuses are the ones this ops session'"'"'s sweep read from today'"'"'s focus file; with none in view, nothing more.'
fpin "$BS" "BT17 not on no change"      'With nothing moved there is no drift line: `No change.` stays the whole reply.'
# The drift text stays recognition-shaped: no counts, no still or yet, no
# overdue or behind. Joined first, so a wrapped word cannot hide.
DRIFT=$(awk '/^When what moved sits off the day/{f=1} f; /stays the whole reply\.$/{exit}' "$BS" | tr -s '[:space:]' ' ')
case $DRIFT in *'stays the whole reply.'*) ;; *) echo "FAIL: BT17 negative -- the drift paragraph has no last line"; fail=1 ;; esac
case $DRIFT in *'sits beside'*) ;; *) echo "FAIL: BT17 negative -- no drift text to check"; fail=1 ;; esac
if printf '%s\n' "$DRIFT" | grep -iwqE 'still|yet|overdue|behind|late|again|[0-9]+'; then
  echo "FAIL: BT17 negative -- the drift text counts, waits or nags: $(printf '%s\n' "$DRIFT" | grep -iwoE 'still|yet|overdue|behind|late|again|[0-9]+' | head -3 | tr '\n' ' ')"; fail=1
fi
nbs_l=$(grep -c '' "$BS")
[ "$nbs_l" -lt 60 ] || { echo "FAIL: BT-size beat skill is $nbs_l lines, want under 60"; fail=1; }

# --- the ops view: the framing, the on-switch and the push block, held once
# in the ops skill; the beat points to it by its markers (one line above).
pin  "$O" "OV section"                  '^### Ops view$'
fpin "$O" "OV framing"                  'The ops view is a page the user opens: a dashboard by the user'"'"'s choice (2026-11-23), never a line in the session.'
fpin "$O" "OV framing rules hold"       'No in-session line points at it uninvited, and every rule above about lists, counts and dashboards still governs what the session says.'
fpin "$O" "OV on-switch"                'It is on when `~/.clutch/opsview.json` exists; with it off, nothing in this section runs.'
# A function, not cat inside $(): bash 3.2 misparses the block's lone quote there.
ov_block() {
  cat <<'OVEOF'
<!-- opsview push -->
The ops view push runs only after a read printed `OPS VIEW: on`:

1. Run `sh "${CLAUDE_PLUGIN_ROOT}/scripts/opsview-sync.sh"`. In a sweep, the record run (see the record step above) is this step: it prints the same lines; a sweep that does not record runs this plain line.
2. `OPS: off`, or `OPS: unchanged` as the second line: the push is done.
3. Otherwise the first line is `OPS: <url>`, and each `OPS_DOC: <collection> <doc_id> <file_path> [if_version=<n>]` line is one document. Load `ArtifactData` first when it is a deferred tool, then send every line in one `ArtifactData` call: action `batch`, `url` from the first line, one entry per line with `op` `set`, its `collection`, `doc_id` and `file_path`, and `if_version` only when the line ends with `if_version=<n>`.
4. Then, for the documents the call wrote, if any, run `sh "${CLAUDE_PLUGIN_ROOT}/scripts/opsview-sync.sh" --ack <collection>/<doc_id>=<version>`, one argument per document, each with the `version` the result gave it; when the call wrote none, go to step 5.
5. Documents the call did not write: send them once more in one `batch`; a document refused on its version first takes `if_version` from one `get` of it, and the rest keep their line's `if_version`. Ack what that wrote, if anything. A document the retry still did not write is a failure, handled by step 6 (`--failed`).
6. Any other failure (a non-zero exit, `ArtifactData` cannot be loaded, the call or the retry fails, a result with no `version`): in a beat, run `sh "${CLAUDE_PLUGIN_ROOT}/scripts/opsview-sync.sh" --failed '<one-line reason>'` and say nothing about the push, whatever that run prints and even when it fails. In a sweep, run the same line with `--failed --speak`; on `OPS: say`, or when that run itself fails, say one line after the situation, outside its seven lines: the ops view stopped updating, and why. On `OPS: quiet`, say nothing. Escape ' as '\''.
7. A push that succeeds is never named. A beat's reply never names the push and is the reply it would be without it: `No change.` stays exact.
<!-- /opsview push -->
OVEOF
}
OV_BLOCK=$(ov_block)
while IFS= read -r ovl; do
  [ -z "$ovl" ] || fpin "$O" "OV push steps" "$ovl"
done <<OVEOF
$OV_BLOCK
OVEOF
OV_HAVE=$(awk '/^<!-- opsview push -->$/{f=1} f; /^<!-- \/opsview push -->$/{exit}' "$O")
[ "$OV_HAVE" = "$OV_BLOCK" ] || { echo "FAIL: OV push steps -- the block between the markers differs from the pinned block"; fail=1; }
fpin "$O" "OV push beat silent"         'in a beat, run `sh "${CLAUDE_PLUGIN_ROOT}/scripts/opsview-sync.sh" --failed '"'"'<one-line reason>'"'"'` and say nothing about the push, whatever that run prints and even when it fails.'
fpin "$O" "OV push sweep speaks"        'In a sweep, run the same line with `--failed --speak`; on `OPS: say`, or when that run itself fails, say one line after the situation, outside its seven lines: the ops view stopped updating, and why.'
fpin "$O" "OV push failed run"          'or when that run itself fails, say one line after the situation'
fpin "$O" "OV push quiet"               'On `OPS: quiet`, say nothing.'
# OV block once: one skill holds the push block, the ops skill, once.
OV_FILES=$(grep -rlxF '<!-- opsview push -->' "$HERE/../skills")
[ "$OV_FILES" = "$HERE/../skills/ops/SKILL.md" ] || { echo "FAIL: OV block once -- held by: $OV_FILES"; fail=1; }
for ovm in '<!-- opsview push -->' '<!-- /opsview push -->'; do
  [ "$(grep -cxF -- "$ovm" "$O")" = 1 ] || { echo "FAIL: OV block once -- $ovm is not in the ops skill exactly once"; fail=1; }
done
fpin "$O" "OV push retry unwritten"     'A document the retry still did not write is a failure, handled by step 6 (`--failed`).'
# The record step: the sweep's one write when the view is on, before the push block.
fpin "$O" "OV record step"              'The record step: after its reads, a sweep records what it read with this run, which is also the push'"'"'s step 1:'
fpin "$O" "OV record snippet"         'sh "${CLAUDE_PLUGIN_ROOT}/scripts/opsview-sync.sh" --sweep <<'"'"'OPS_SWEEP'"'"
fpin "$O" "OV record template"          '{"items": [{"key": "<kind>:<ref>", "kind": "<pr|slack|meeting|linear|other>", "ref": "<https link or null>", "title": "<short title>", "state": "<state>", "waiting_on": "<name or role, or null>", "ticket": "<ticket id or null>"}]}'
fpin "$O" "OV record rules"             'One item per thing the sweep read that is live today: a PR waiting on a review, a thread waiting on a reply, today'"'"'s meeting, a ticket in motion.'
fpin "$O" "OV record rules"             '`key` uses the wait-loop ref forms (`gh:<owner>/<repo>#<number>`, `slack:<channel>/<thread ts>`, `linear:<issue id>`), and `cal:<event id>` for a meeting.'
fpin "$O" "OV record rules"             '`title` is the item'"'"'s own title, never message text; `waiting_on` is a display name or role as the item shows it, never anything from `~/.clutch/people.md`; `ticket` is the first ticket id in the PR'"'"'s branch name or title, else null.'
# The tablet section holds the same sentence, so this one is pinned inside Ops view.
awk '/^### Ops view$/{f=1;next} /^### /{f=0} f' "$O" | grep -qxF 'The heredoc is quoted, so the items need JSON escaping only.' \
  || { echo "FAIL: OV record rules -- the quoted-heredoc sentence is not in Ops view"; fail=1; }
fpin "$O" "OV record rules"             'Exit status 2 names on stderr what it refused: fix the items once and run it again; if that fails too, it is a push failure.'
# A partial sweep never records: ops_sync would mark the integration it skipped present:false.
awk '/^### Ops view$/{f=1;next} /^### /{f=0} f' "$O" | grep -qxF 'When the sweep skipped or failed to read an integration it tried to read this sweep, it does not record: push step 1 runs plain `opsview-sync.sh` (no `--sweep`) instead, so sessions and waits still push and the last full sweep record stays. An integration that is not set up, or is unavailable all session, is not skipped here, so it never blocks the record.' \
  || { echo "FAIL: OV partial sweep -- the no-record rule is not in Ops view"; fail=1; }
fpin "$O" "OV record null"              'A missing value is JSON null, never the string `"null"`.'
fpin "$O" "sweep window unreadable"     'Exit status 2 means the worklog is unreadable: say so in one line, never that there is no peer context, and the sweep goes on.'
awk '/^It is on when `~\/\.clutch\/opsview\.json` exists/{s=NR} /--sweep <<.OPS_SWEEP.$/{r=NR} /^<!-- opsview push -->$/{p=NR} END{exit !(s && r && p && s < r && r < p)}' "$O" \
  || { echo "FAIL: OV record step -- not between the on-switch sentence and the push block"; fail=1; }
# The section sits before Session close.
awk '/^### Ops view$/{v=NR} /^### Session close$/{c=NR} END{exit !(v && c && v < c)}' "$O" \
  || { echo "FAIL: OV section -- not before ### Session close"; fail=1; }

# --- the tablet inbox: the sweep claims, reads, sorts and routes it once
pin  "$O" "tablet: section"             '^### Tablet inbox$'
fpin "$O" "tablet: read in the sweep"   'Read the tablet inbox once, after the tick pass (see Tablet inbox).'
fpin "$O" "tablet: Step 3 writes"       'and the tablet inbox items (see Tablet inbox); the rest'
fpin "$O" "tablet: Step 5 writes"       'the sweep itself still writes nothing beyond its L2 and Auto lines and the tablet inbox items, and the ops view record and push.'
fpin "$O" "tablet: buckets not a key"   'An optional `### Buckets` list under `## Ops` sorts the tablet inbox (see Tablet inbox); it is not a missing key either.'
fpin "$O" "tablet: empty is silent"     'Empty output: nothing arrived; say nothing about the tablet.'
fpin "$O" "tablet: other error"         'Any other error: one line, and the sweep goes on.'
fpin "$O" "tablet: stderr on rc 0"      'A claim or route that exits 0 but prints a `tablet:` line on stderr: name it once, in one line.'
fpin "$O" "tablet: before morning"      'The sweep reads it once, after the tick pass, whether or not today'"'"'s focus file exists yet:'
fpin "$O" "tablet: focus path always"   'Pass `--focus-file` whenever `~/.clutch/rituals.md` sets a focus file, even before today'"'"'s exists.'
fpin "$O" "tablet: waiting file"        'When today'"'"'s focus file does not exist yet, work tasks, notes and actions wait in `<state dir>/tablet.md` under today'"'"'s date instead, and the next sweep or morning moves them into today'"'"'s focus file once it exists.'
fpin "$O" "tablet: fold first"          'At the start of the tablet step, when `~/.clutch/rituals.md` sets a state dir and a focus file, move what waits in `<state dir>/tablet.md` into today'"'"'s focus file:'
fpin "$O" "tablet: fold command"        'sh "${CLAUDE_PLUGIN_ROOT}/scripts/tablet-inbox.sh" fold --work-state-dir '"'"'<state dir>'"'"' --focus-file '"'"'<today'
fpin "$O" "tablet: fold paths"          'Fill both paths as for the route below.'
fpin "$O" "tablet: fold named once"     'A `folded` line names the moved items once, in one line, never counting them.'
fpin "$O" "tablet: fold errors"         'A fold that exits 3 is unmentioned; any other fold error gets one line naming `<state dir>/tablet.md`, and the sweep goes on.'
fpin "$O" "tablet: set-but-missing dir" 'with no state dir set in `~/.clutch/rituals.md` drop `--work-state-dir` too; a state dir that is set but missing keeps `--work-state-dir`.'
case $OJ in *'morning moves them into the focus file it creates'*)
  echo "FAIL: ops -- waiting lines still wait only for morning"; fail=1 ;; esac
fpin "$O" "tablet: waiting line"        'Work items in `waiting` get their own line, named the same way: they wait for today'"'"'s focus file.'
fpin "$O" "tablet: no focus question"   'Never ask the user about a missing focus file: morning creates it.'
fpin "$O" "tablet: no count at all"     'A tablet line never counts captures, pages, items or questions, in digits or in words: not "all three captures".'
case $OJ in *'skip the tablet inbox'*|*'does not exist yet, skip'*)
  echo "FAIL: ops -- the tablet inbox still skips a sweep for a missing focus file"; fail=1 ;; esac
fpin "$O" "tablet: own reading first"   'Sort each item by its own reading first: one that reads clearly as work or as personal takes that bucket.'
fpin "$O" "tablet: hints when unclear"  'Only an item that reads unclear takes a hint, in order:'
fpin "$O" "tablet: hint never forces"   'A hint alone never makes work of an item that reads personal.'
fpin "$O" "tablet: Daily date"          '`day_2026_1_5` is 2026-01-05'
fpin "$O" "tablet: no day, no date"     'Leave `date` out when the item has no day of its own: a typed task whose `date` is empty, a page outside Daily.'
fpin "$O" "tablet: rc 2 retry once"     'Exit status 2 names on stderr what it refused: fix the items once and run the route again; if that fails too, say so in one line.'
fpin "$O" "tablet: never release after" 'Never release after a route call, whatever its exit status'
fpin "$O" "tablet: release before route" 'If the sweep stops after the claim and before any route call, release them'
fpin "$O" "tablet: pool correction"     'move its line between today'"'"'s focus file, `<state dir>/tablet.md`, `~/.clutch/captures.md` and `~/.clutch/personal.md` in that turn.'
fpin "$O" "tablet: never guess work"    'Never guess work: an unsure item files with the personal ones, marked unsure.'
fpin "$O" "tablet: pass every folder"   'Pass every claimed folder but a `held` one, and under it in `pages_read` list only the `page_id`s you actually read'
fpin "$O" "tablet: unread page holds"   'A folder with a page you did not read is held, not retired, and the next sweep reads it again.'
fpin "$O" "tablet: personal sink"       'every personal and unsure item, ideas included, in `~/.clutch/personal.md`'
fpin "$O" "tablet: route non-zero"      'A route that exits non-zero filed nothing.'
fpin "$O" "tablet: never counted"       'one line per bucket that got items, naming them shortened, never counting them'
fpin "$O" "tablet: focus file missing"  'A capture held for a missing focus file, which happens only when the state dir is missing too, gets one line: the tablet pages wait for today'"'"'s focus file.'
fpin "$O" "tablet: other hold"          'A capture held for another reason gets one line naming the reason.'
fpin "$O" "tablet: personal stays"      'A personal or unsure item never goes to the state dir, the fomo pool or any integration.'
fpin "$O" "tablet: tick never reads"    'A tick never reads the tablet inbox.'
fpin "$O" "tablet: inside seven lines"  'The tablet lines follow what moved, inside the same seven lines.'
fpin "$O" "tablet: never delegated"     'Tablet items are filed, never classified against the delegation policy: no L2 or Auto line acts on one.'
fpin "$O" "tablet: no focus file"       'With no focus file set in `~/.clutch/rituals.md`, drop `--focus-file`'
fpin "$O" "tablet: absolute paths"      'Fill `<state dir>` and `<today'"'"'s focus file>` with absolute paths, never a `~` form; inside the single quotes, escape '"'"' as '"'"'\'"'"''"'"'.'
# Paired with the pins above: the skill calls only the wrapper, and an unread
# folder is passed (held by route), never left out (its claim would go uncounted).
npy=$(grep -ci python "$O")
[ "$npy" = 0 ] || { echo "FAIL: ops -- the skill names python ($npy hit)"; fail=1; }
case $OJ in *'Leave out a folder'*|*'Pass a folder only when'*)
  echo "FAIL: ops -- the skill still tells the model to leave out an unread folder"; fail=1 ;; esac
# Release after a failed route un-counts the claim, so a refusal would loop forever.
case $OJ in *'and run release'*|*'run release, and the sweep'*|*'Run release only when'*|*'note name).'*)
  echo "FAIL: ops -- a replaced release or date rule is back"; fail=1 ;; esac
fpin "$R" "README: tablet inbox"        'When the tablet inbox has new pages or typed tasks, the sweep files each line once: work under `## From the tablet` in today'"'"'s focus file (or in `<state dir>/tablet.md` until that file exists) and work ideas in the fomo pool, personal and unsure ones in `~/.clutch/personal.md`, and it names what arrived without counting it.'
fpin "$R" "README safe: ops reads"      'Ops also reads the tablet inbox under `~/.clutch/inbox/`, and `~/.clutch/people.md` when it exists, to sort what arrived.'
fpin "$R" "README safe: waiting file"   'before today'"'"'s focus file exists, work lines wait in `<state dir>/tablet.md` and move into that file once it does'
fpin "$R" "README safe: ops writes"     '`/clutch:ops` files them: work lines into today'"'"'s focus file (or, with no focus file set, `~/.clutch/personal.md`)'
fpin "$R" "README safe: helper imports" 'its test suite parses its imports and fails on any network module'
# The ops view (2.19.0): the README names the item, the push, the reads, the writes and the allow rule.
fpin "$R" "README: ops view item"       '4. **The ops view** (optional). `~/.clutch/opsview.json` turns it on: the ops session'"'"'s beat and sweeps push sessions, waits and sweep items to your private Ops view page through `scripts/opsview-sync.sh`, which runs `tools/ops_sync/ops_sync.py`.'
fpin "$R" "README: ops view off"        'With the file absent nothing changes.'
fpin "$R" "README: ops view partial"    'A sweep that skipped or failed to read an integration it tried keeps the last sweep record and pushes only sessions and waits; a push that fails is said once, by a sweep, never by a beat.'
fpin "$R" "README: beat push"           '`/clutch:beat` checks the integrations its waits name, at most once an hour when another session logged a move, or sooner for a PR it can merge, on its silent check'"'"'s wake (every hour with `CLUTCH_POLL=off`), while an ops session is open, and with the ops view on it sends what changed to your Ops view page in one `ArtifactData` batch, plus one retry when a document is refused.'
fpin "$R" "README: ops_sync sends nothing" '`tools/ops_sync/ops_sync.py` sends nothing either: it writes local files, and its test suite fails on any network import; the model makes the one `ArtifactData` batch, plus one retry when a document is refused.'
fpin "$R" "README: ops push"            '`/clutch:ops` and `/clutch:morning` check the integrations you named, and with the ops view on `/clutch:ops` also pushes to your Ops view page.'
fpin "$R" "README: ops view unavailable" 'An integration unavailable for a whole session loses its earlier sweep items from the page until a sweep reads it again.'
fpin "$R" "README: ops view reads"      'With the ops view on (`~/.clutch/opsview.json` exists), the ops session'"'"'s beat and sweeps also read that file, and `~/.clutch/people.md` to keep its lines out of what they send.'
fpin "$R" "README: ops view writes"     'With the ops view on, the ops session'"'"'s beat and sweeps also write `~/.clutch/opsview/` and `~/.clutch/sweep.json` without a command, and send what changed to your private Ops view page; a write cut short can leave `~/.clutch/.sweep.json.tmp` or a dot-named `.tmp` file under `~/.clutch/opsview/`, which the next run overwrites.'
fpin "$R" "README: opsview allow rule"  'With the ops view on, the beat and sweeps also run `scripts/opsview-sync.sh`: allow `Bash(sh */clutch/*/scripts/opsview-sync.sh*)`, or `Bash(sh <checkout>/scripts/opsview-sync.sh*)` from a checkout, the same way.'
if tr -s '[:space:]' ' ' < "$R" | grep -qE 'and only reads, until|armed sweep only reads and speaks:'; then
  echo "FAIL: README: armed sweep -- still says it only reads, with no ops view push"; fail=1
fi

# --- local mirror of the private-vocab, intent, F and G wording gates.
# Same regex strings as de-private.test.sh; rc 1 = clean, 0 = leak,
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
check_empty "A private-vocab (ops)" -niE "$PAT_A" "$O"
check_empty "C intent (ops)"        -nE  "$PAT_C" "$O"
check_empty "E fuel (ops)"          -niE "$PAT_E" "$O"
check_empty "F daemon (ops)"        -niE "$PAT_F" "$O"
check_empty "G template (ops)"      -nF  "$PAT_T" "$O"
check_empty "A private-vocab (watch)" -niE "$PAT_A" "$WS"
check_empty "C intent (watch)"        -nE  "$PAT_C" "$WS"
check_empty "E fuel (watch)"          -niE "$PAT_E" "$WS"
check_empty "F daemon (watch)"        -niE "$PAT_F" "$WS"
check_empty "G template (watch)"      -nF  "$PAT_T" "$WS"
check_empty "A private-vocab (beat)" -niE "$PAT_A" "$BS"
check_empty "C intent (beat)"        -nE  "$PAT_C" "$BS"
check_empty "E fuel (beat)"          -niE "$PAT_E" "$BS"
check_empty "F daemon (beat)"        -niE "$PAT_F" "$BS"
check_empty "G template (beat)"      -nF  "$PAT_T" "$BS"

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

[ "$fail" -eq 0 ] || exit 1

# --- behavior: a declared espresso gear rides every turn and counts as a
# declaration at the session boundary.
mkdir "$T/scripts"
cp "$A" "$T/scripts/anchor.sh"
cp "$HERE/../scripts/prelude.sh" "$T/scripts/prelude.sh"
RUN="$T/scripts/anchor.sh"
mkdir "$T/repo"
git -C "$T/repo" init -q
git -C "$T/repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m seed
mkdir -p "$T/repo/.clutch"
Q='build, ideate, ops, review, or investigate?'

# heartbeat: espresso -> tempo line names the gear and its shape
printf 'espresso\n' > "$T/repo/.clutch/tempo"
OUT=$(cd "$T/repo" && sh "$HB" </dev/null); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: heartbeat exited $RC with espresso"; exit 1; }
printf '%s\n' "$OUT" | grep -q 'tempo gear: espresso (tight convergence, one divergent pulse)' \
  || { echo "FAIL: heartbeat missing the espresso tempo line: $OUT"; exit 1; }

# anchor on resume with espresso declared -> no question, file intact
OUT=$(cd "$T/repo" && printf '%s' '{"source":"resume"}' | sh "$RUN"); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: anchor exited $RC on resume with espresso"; exit 1; }
printf '%s\n' "$OUT" | grep -qF "$Q" \
  && { echo "FAIL: resume with espresso declared still asks the intent question"; exit 1; }
grep -q '^espresso$' "$T/repo/.clutch/tempo" \
  || { echo "FAIL: resume wiped or mangled an espresso tempo"; exit 1; }

# anchor on startup -> the ask names all five focuses as its final line
OUT=$(cd "$T/repo" && printf '%s' '{"source":"startup"}' | sh "$RUN"); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: anchor exited $RC on startup"; exit 1; }
printf '%s\n' "$OUT" | tail -n 1 | grep -qF "$Q" \
  || { echo "FAIL: startup ask does not name the five focuses as its final line"; exit 1; }

# --- O-run: the skill's own worklog read line, run against the real
# prelude.sh from a plain dir, prints a fresh on: claim and hides a 5 h one.
# The plugin root must be fully substituted and is unset for the run, so an
# inherited CLAUDE_PLUGIN_ROOT cannot carry a line the substitution missed.
LINE=$(grep -F 'sh -c' "$O" | grep -F 'clutch_worklog_window')
[ "$(printf '%s\n' "$LINE" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-run wants exactly one sh -c line reading clutch_worklog_window, got: $LINE"; exit 1; }
# subroot <line>: the line with ${CLAUDE_PLUGIN_ROOT} replaced by the repo root.
subroot() {
  printf '%s\n' "$1" | RR=$(cd "$HERE/.." && pwd) awk '{
    k = "${CLAUDE_PLUGIN_ROOT}"; i = index($0, k)
    if (i) $0 = substr($0, 1, i - 1) ENVIRON["RR"] substr($0, i + length(k))
    print }'
}
CMD=$(subroot "$LINE")
case "$CMD" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-run -- plugin root left unsubstituted: $CMD"; exit 1 ;;
esac
unset CLAUDE_PLUGIN_ROOT
NOW=$(date +%s)
mkdir -p "$HOME/.clutch" "$T/plain"
printf '%s proj on: fresh-claim\n%s proj on: stale-claim\n' "$NOW" "$((NOW - 5 * 3600))" > "$HOME/.clutch/worklog.md"
OUT=$(cd "$T/plain" && sh -c "$CMD"); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: O-run exited $RC: $CMD"; exit 1; }
[ "$OUT" = "proj on: fresh-claim" ] \
  || { echo "FAIL: O-run wanted only the fresh claim, got: $OUT"; exit 1; }

# --- O-OV0-O-OV1: the ops view tail on the sweep's worklog read. OLD_OR is the
# 2.18.1 line; the skill's line is it plus the tail. Off (no
# ~/.clutch/opsview.json, or a directory there), both lines print, exit and
# leave the same tree; on, the new line adds one last line `OPS VIEW: on`
# whatever the read's rc, and keeps the rc.
OLD_OR='sh -c '"'"'. "${CLAUDE_PLUGIN_ROOT}/scripts/prelude.sh" && clutch_worklog_window'"'"
OR_TAIL='; R=$?; [ ! -f "$HOME/.clutch/opsview.json" ] || echo "OPS VIEW: on"; exit $R'
[ "$LINE" = "${OLD_OR%?}$OR_TAIL'" ] \
  || { echo "FAIL: O-OV tail -- the read line is not the 2.18.1 line plus the tail: $LINE"; exit 1; }
OLD_OCMD=$(subroot "$OLD_OR")
# orun <cmd> <claims|quiet|none|unread> [on|dir]: a fresh HOME; sets OUT, RC and TREE.
orun() {
  HOME="$T/ov-home"; export HOME
  chmod -R u+rw "$HOME" 2>/dev/null; rm -rf "$HOME"; mkdir -p "$HOME"
  case $2 in
    claims|unread) mkdir -p "$HOME/.clutch"
      printf '%s proj on: fresh-claim\n%s proj on: stale-claim\n' "$NOW" "$((NOW - 5 * 3600))" > "$HOME/.clutch/worklog.md" ;;
    quiet) mkdir -p "$HOME/.clutch"
      printf '%s proj on: stale-claim\n' "$((NOW - 5 * 3600))" > "$HOME/.clutch/worklog.md" ;;
  esac
  [ "$2" = unread ] && chmod 000 "$HOME/.clutch/worklog.md"
  case ${3:-} in
    on) mkdir -p "$HOME/.clutch"; : > "$HOME/.clutch/opsview.json" ;;
    dir) mkdir -p "$HOME/.clutch/opsview.json" ;;
  esac
  OUT=$(cd "$T/plain" && sh -c "$1" 2>&1); RC=$?
  chmod 644 "$HOME/.clutch/worklog.md" 2>/dev/null
  TREE=$(cd "$HOME" && find . | LC_ALL=C sort && find . -type f | LC_ALL=C sort | while IFS= read -r f; do cat "$f"; done)
}
ork='claims quiet none'
if [ "$(id -u)" = 0 ]; then echo "SKIP: O-OV unread (root reads through chmod)"; else ork="$ork unread"; fi
for k in $ork; do
  orun "$OLD_OCMD" "$k"; o_out=$OUT; o_rc=$RC; o_tree=$TREE
  case "$k:$o_rc:${o_out:+set}" in claims:0:set|quiet:0:|none:1:|unread:2:*) ;;
    *) echo "FAIL: O-OV0 [$k] -- fixture gives rc $o_rc [$o_out]"; exit 1 ;; esac
  orun "$CMD" "$k"
  [ "$RC" = "$o_rc" ] && [ "$OUT" = "$o_out" ] \
    || { echo "FAIL: O-OV0 [$k] off -- rc $RC [$OUT], 2.18.1 rc $o_rc [$o_out]"; exit 1; }
  [ "$TREE" = "$o_tree" ] || { echo "FAIL: O-OV0 [$k] -- the off run left another tree"; exit 1; }
  for m in on dir; do
    orun "$OLD_OCMD" "$k" "$m"; o_out=$OUT; o_rc=$RC
    want=$o_out
    # Unlike the beat's line, this one has no `|| exit`: the tag follows any rc.
    if [ "$m" = on ]; then
      if [ -n "$o_out" ]; then want="$o_out
OPS VIEW: on"; else want='OPS VIEW: on'; fi
    fi
    orun "$CMD" "$k" "$m"
    [ "$RC" = "$o_rc" ] && [ "$OUT" = "$want" ] \
      || { echo "FAIL: O-OV1 [$k $m] -- rc $RC [$OUT], want rc $o_rc [$want]"; exit 1; }
  done
done

# --- O-OV2: the skill's record snippet, filled with one item whose title holds
# a space, a quote and a $, run under sh and zsh -f. On: sweep.json holds the
# item as written and the run prints `OPS: <url>`, then an `OPS_DOC: sweep`
# line. Off (O-OV2b): `OPS: off` and the HOME tree unchanged.
nrs=$(awk '/^[ \t]*```sh/{n++; f=1; b[n] = ""; next} /^[ \t]*```/{f=0} f{b[n] = b[n] $0 "\n"}
  END {k = 0; for (i = 1; i <= n; i++) if (index(b[i], "--sweep <<")) {k++; s = b[i]}
       printf "%s", s > out; print k}' out="$T/rec.raw" "$O")
[ "$nrs" = 1 ] || { echo "FAIL: O-OV2 wants exactly one sh block running --sweep, got $nrs"; exit 1; }
subroot "$(cat "$T/rec.raw")" > "$T/rec.tpl"
case $(cat "$T/rec.tpl") in *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-OV2 -- plugin root left unsubstituted"; exit 1 ;; esac
RT='Or'"'"'s \"fix\" $HOME' awk '
  function rl(s, a, b,   i) { i = index(s, a); return i ? substr(s, 1, i - 1) b substr(s, i + length(a)) : s }
  { $0 = rl($0, "<kind>:<ref>", "gh:o/r#7"); $0 = rl($0, "<pr|slack|meeting|linear|other>", "pr")
    $0 = rl($0, "<https link or null>", "https://github.com/o/r/pull/7"); $0 = rl($0, "<short title>", ENVIRON["RT"])
    $0 = rl($0, "<state>", "review requested"); $0 = rl($0, "<name or role, or null>", "Or")
    print rl($0, "<ticket id or null>", "ENG-7") }' "$T/rec.tpl" > "$T/rec.sh"
grep -q '<[a-z]' "$T/rec.sh" && { echo "FAIL: O-OV2 -- a placeholder is left unfilled: $(cat "$T/rec.sh")"; exit 1; }
if ! PY=$(command -v python3); then
  echo "SKIP: O-OV2 (no python3)"
else
  OVURL='https://example.test/ops-view'
  SHELLS=sh
  if command -v zsh >/dev/null 2>&1; then SHELLS="sh zsh"; else echo "SKIP: O-OV2 zsh (no zsh)"; fi
  for sh in $SHELLS; do
    [ "$sh" = zsh ] && run="zsh -f" || run=sh
    HOME="$T/ovr-$sh"; export HOME
    mkdir -p "$HOME/.clutch"
    printf '{"url": "%s"}\n' "$OVURL" > "$HOME/.clutch/opsview.json"
    OUT=$(cd "$T/plain" && $run "$T/rec.sh" 2>"$T/rec.err"); RC=$?
    [ "$RC" = 0 ] && [ "$(printf '%s\n' "$OUT" | head -n 1)" = "OPS: $OVURL" ] \
      && printf '%s\n' "$OUT" | grep -q '^OPS_DOC: sweep gh:o~2Fr~237 /' \
      || { echo "FAIL: O-OV2 [$sh] -- rc $RC: $OUT / $(cat "$T/rec.err")"; exit 1; }
    "$PY" -B -c 'import json, sys
it = json.load(open(sys.argv[1]))["items"]
want = [{"key": "gh:o/r#7", "kind": "pr", "ref": "https://github.com/o/r/pull/7", "title": "Or'"'"'s \"fix\" $HOME", "state": "review requested", "waiting_on": "Or", "ticket": "ENG-7"}]
sys.exit(0 if it == want else 1)' "$HOME/.clutch/sweep.json" \
      || { echo "FAIL: O-OV2 [$sh] -- sweep.json does not hold the item as written: $(cat "$HOME/.clutch/sweep.json" 2>&1)"; exit 1; }
    # O-OV2c: a partial sweep's plain run (no --sweep) keeps the earlier sweep item present.
    OUT=$(cd "$T/plain" && sh "$(cd "$HERE/.." && pwd)/scripts/opsview-sync.sh" 2>&1); RC=$?
    PF=$(printf '%s\n' "$OUT" | awk '$1 == "OPS_DOC:" && $2 == "sweep" && $3 == "gh:o~2Fr~237" {print $4}')
    [ "$RC" = 0 ] && [ -n "$PF" ] && "$PY" -B -c 'import json, sys
sys.exit(0 if json.load(open(sys.argv[1])).get("present") is True else 1)' "$PF" \
      || { echo "FAIL: O-OV2c [$sh] -- the plain run did not keep the sweep item present: rc $RC: $OUT"; exit 1; }
    # O-OV2b: the view off, the same snippet prints OPS: off and writes nothing.
    HOME="$T/ovr-off-$sh"; export HOME
    mkdir -p "$HOME/.clutch"
    OB=$(find "$HOME" | LC_ALL=C sort)
    OUT=$(cd "$T/plain" && $run "$T/rec.sh" 2>&1); RC=$?
    [ "$RC" = 0 ] && [ "$OUT" = 'OPS: off' ] && [ "$(find "$HOME" | LC_ALL=C sort)" = "$OB" ] \
      || { echo "FAIL: O-OV2b [$sh] -- rc $RC: $OUT / $(find "$HOME")"; exit 1; }
  done
fi

# --- O-tick: the skill's one tick read line, root substituted like O-run.
TLINE=$(grep -F 'sh -c' "$O" | grep -F 'clutch_open_loops')
[ "$(printf '%s\n' "$TLINE" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-tick wants exactly one sh -c line reading clutch_open_loops, got: $TLINE"; exit 1; }
TCMD=$(subroot "$TLINE")
case "$TCMD" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-tick -- plugin root left unsubstituted: $TCMD"; exit 1 ;;
esac
# tick: run the tick read line from the arm dir; sets TOUT and TRC.
tick() { TOUT=$(cd "$T/armdir" && sh -c "$TCMD" 2>/dev/null); TRC=$?; }

# --- O-arm: the skill's wait snippet, filled the way the prose says, writes
# one wait: line; the tick line reads it; the constitution's moved: closes it.
nws=$(awk '/^[ \t]*```sh/{n++; f=1; b[n] = ""; next} /^[ \t]*```/{f=0} f{b[n] = b[n] $0 "\n"}
  END {k = 0; for (i = 1; i <= n; i++) if (index(b[i], " wait: ")) {k++; s = b[i]}
       printf "%s", s > out; print k}' out="$T/wsnip.raw" "$O")
[ "$nws" = 1 ] || { echo "FAIL: O-arm wants exactly one sh block with ' wait: ', got $nws"; exit 1; }
WK='slack:D0T/1.1' WB='1.1' WX="Or'\\''s reply" awk '
  function rl(s, a, b,   i) { i = index(s, a); return i ? substr(s, 1, i - 1) b substr(s, i + length(a)) : s }
  { $0 = rl($0, "<kind>:<ref>", ENVIRON["WK"]); $0 = rl($0, "<baseline>", ENVIRON["WB"])
    print rl($0, "<text>", ENVIRON["WX"]) }' "$T/wsnip.raw" > "$T/wsnip.sh"
mkdir -p "$T/armdir"
# armhome <name>: a fresh scratch HOME with no ~/.clutch.
armhome() { HOME="$T/arm-$1"; export HOME; W="$HOME/.clutch/worklog.md"; mkdir -p "$HOME"; }

# (a) no ~/.clutch: silent, created, exactly one literal wait: line
armhome a
OUT=$(cd "$T/armdir" && sh "$T/wsnip.sh" 2>/dev/null); RC=$?
[ "$RC" = 0 ] || { echo "FAIL: O-arm (a) -- snippet exited $RC"; exit 1; }
[ -z "$OUT" ] || { echo "FAIL: O-arm (a) -- snippet wrote stdout: $OUT"; exit 1; }
[ -d "$HOME/.clutch" ] || { echo "FAIL: O-arm (a) -- ~/.clutch not created"; exit 1; }
[ "$(grep -c . "$W" 2>/dev/null)" = 1 ] \
  && grep -qE "^[0-9]+ armdir wait: slack:D0T/1\\.1 1\\.1 Or's reply\$" "$W" \
  || { echo "FAIL: O-arm (a) -- want one wait: line, got: $(cat "$W" 2>/dev/null)"; exit 1; }

# (b) the tick read line prints exactly that line
tick
[ "$TRC" = 0 ] && [ "$TOUT" = "$(cat "$W")" ] \
  || { echo "FAIL: O-arm (b) -- tick rc $TRC, got: $TOUT"; exit 1; }

# (c) the constitution's snippet with moved: and the same ref closes it
nsh=$(grep -c '^```sh' "$C")
[ "$nsh" = 1 ] || { echo "FAIL: O-arm (c) -- constitution has $nsh sh blocks, want 1"; exit 1; }
awk '/```sh/{n++; f=1; next} /```/{f=0} f && n == 1' "$C" | CV='moved:' CX='slack:D0T/1.1 Or replied' awk '
  function rl(s, a, b,   i) { i = index(s, a); return i ? substr(s, 1, i - 1) b substr(s, i + length(a)) : s }
  { $0 = rl($0, "<moved:|on:>", ENVIRON["CV"]); print rl($0, "<one line>", ENVIRON["CX"]) }' > "$T/msnip.sh"
(cd "$T/armdir" && sh "$T/msnip.sh" >/dev/null 2>&1)
tick
[ "$TRC" = 0 ] && [ -z "$TOUT" ] \
  || { echo "FAIL: O-arm (c) -- loop still open after moved: (rc $TRC): $TOUT"; exit 1; }

# (d) an unwritable worklog: MISS
if [ "$(id -u)" = 0 ]; then
  echo "SKIP: O-arm (d) (root writes through chmod 444)"
else
  armhome d
  mkdir -p "$HOME/.clutch" && : > "$W" && chmod 444 "$W"
  OUT=$(cd "$T/armdir" && sh "$T/wsnip.sh" 2>/dev/null)
  chmod 644 "$W"
  [ "$OUT" = MISS ] || { echo "FAIL: O-arm (d) -- expected MISS, got: $OUT"; exit 1; }
fi

# (e) no worklog: the tick line keeps clutch_open_loops' rc 1, prints nothing
armhome e
tick
[ "$TRC" = 1 ] && [ -z "$TOUT" ] && [ ! -e "$HOME/.clutch" ] \
  || { echo "FAIL: O-arm (e) -- want rc 1, empty, nothing created; rc $TRC: $TOUT"; exit 1; }

# (e2) an unreadable worklog: the tick line exits 2 (unreadable), not 1
if [ "$(id -u)" = 0 ]; then
  echo "SKIP: O-arm (e2) (root reads chmod 000 files)"
else
  armhome e2
  mkdir -p "$HOME/.clutch" && : > "$W" && chmod 000 "$W"
  tick
  chmod 644 "$W"
  [ "$TRC" = 2 ] && [ -z "$TOUT" ] \
    || { echo "FAIL: O-arm (e2) -- want rc 2, empty; rc $TRC: $TOUT"; exit 1; }
fi

# (f) a long wait line is read cut to 300 bytes
armhome f
mkdir -p "$HOME/.clutch"
LONG=$(awk 'BEGIN { while (n++ < 400) printf "x" }')
printf '%s proj wait: gh:o/r#9 t9 %s\n' "$(date +%s)" "$LONG" > "$W"
tick
[ "$TRC" = 0 ] && [ "$(printf '%s' "$TOUT" | wc -c | tr -d ' ')" = 300 ] \
  && printf '%s\n' "$TOUT" | grep -qE '^[0-9]+ proj wait: gh:o/r#9 t9 x+$' \
  || { echo "FAIL: O-arm (f) -- want the line cut to 300 bytes; rc $TRC: $TOUT"; exit 1; }

# (g) a wait text ending in one invalid byte (a %.200s cut mid-glyph) hides
# no newer loop when the tick runs in a UTF-8 locale.
armhome g
mkdir -p "$HOME/.clutch"
printf '%s proj wait: gh:o/r#1 t1 caf\303\n%s proj wait: gh:o/r#2 t2 newer\n' "$(date +%s)" "$(date +%s)" > "$W"
TOUT=$(cd "$T/armdir" && LC_ALL=en_US.UTF-8 sh -c "$TCMD" 2>&1); TRC=$?
[ "$TRC" = 0 ] && printf '%s\n' "$TOUT" | grep -qF ' gh:o/r#1 ' \
  && printf '%s\n' "$TOUT" | grep -qF ' gh:o/r#2 ' \
  || { echo "FAIL: O-arm (g) -- want both loops under UTF-8; rc $TRC: $TOUT"; exit 1; }

# --- O-tag: the watch skill's tagged read line against the ops wait snippet.
# rl1 <string> <from> <to>: the first <from> replaced by <to>, literally.
rl1() {
  printf '%s\n' "$1" | RA=$2 RB=$3 awk '{ i = index($0, ENVIRON["RA"])
    if (i) $0 = substr($0, 1, i - 1) ENVIRON["RB"] substr($0, i + length(ENVIRON["RA"]))
    print }'
}
GLINE=$(grep -F 'sh -c' "$WS" | grep -F 'clutch_owned_loops')
[ "$(printf '%s\n' "$GLINE" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-tag wants exactly one sh -c line reading clutch_owned_loops, got: $GLINE"; exit 1; }
GBAD=$(subroot "$GLINE")
case "$GBAD" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-tag -- plugin root left unsubstituted: $GBAD"; exit 1 ;;
esac
GCMD=$(rl1 "$GBAD" '@<tag>' '@0123abcd')
[ "$GCMD" != "$GBAD" ] || { echo "FAIL: O-tag -- no @<tag> to fill in: $GLINE"; exit 1; }
# wfill <ref> <text> <out>: the ops wait snippet filled with <ref> and <text>.
wfill() {
  WK=$1 WB='2026-11-13T10:00:00Z' WX=$2 awk '
    function rl(s, a, b,   i) { i = index(s, a); return i ? substr(s, 1, i - 1) b substr(s, i + length(a)) : s }
    { $0 = rl($0, "<kind>:<ref>", ENVIRON["WK"]); $0 = rl($0, "<baseline>", ENVIRON["WB"])
      print rl($0, "<text>", ENVIRON["WX"]) }' "$T/wsnip.raw" > "$3"
}
# owned <cmd>: run a tagged read line from the arm dir; sets GOUT, GRC, $T/gerr.
owned() { GOUT=$(cd "$T/armdir" && sh -c "$1" 2>"$T/gerr"); GRC=$?; }

# (a) an owned wait: the tagged read prints exactly that line
armhome ga
wfill 'gh:o/r#7' "@0123abcd Or'\\''s review" "$T/gsnip-own.sh"
(cd "$T/armdir" && sh "$T/gsnip-own.sh" >/dev/null 2>&1)
OWN=$(cat "$W" 2>/dev/null)
printf '%s\n' "$OWN" | grep -qE "^[0-9]+ armdir wait: gh:o/r#7 2026-11-13T10:00:00Z @0123abcd Or's review\$" \
  || { echo "FAIL: O-tag (a) -- want one owned wait: line, got: $OWN"; exit 1; }
owned "$GCMD"
[ "$GRC" = 0 ] && [ "$GOUT" = "$OWN" ] \
  || { echo "FAIL: O-tag (a) -- rc $GRC, got: $GOUT"; exit 1; }

# (b) another session's wait and an untagged one stay out of the read
wfill 'gh:o/r#8' '@ffffffff Eve review' "$T/gsnip-other.sh"
wfill 'gh:o/r#9' 'Dan review' "$T/gsnip-plain.sh"
(cd "$T/armdir" && sh "$T/gsnip-other.sh" && sh "$T/gsnip-plain.sh") >/dev/null 2>&1
[ "$(grep -c . "$W")" = 3 ] || { echo "FAIL: O-tag (b) -- want 3 wait lines, got: $(cat "$W")"; exit 1; }
owned "$GCMD"
[ "$GRC" = 0 ] && [ "$GOUT" = "$OWN" ] \
  || { echo "FAIL: O-tag (b) -- rc $GRC, got: $GOUT"; exit 1; }

# (c) a peer waits on the same ref; the watch writes its tagged moved: line,
# then the re-held wait (both forms pinned in W5e and W12) with the
# constitution's snippet: the owned read is that one re-held line, and the
# peer still reads its own wait.
wfill 'gh:o/r#7' '@ffffffff Eve on mine too' "$T/gsnip-peer7.sh"
(cd "$T/armdir" && sh "$T/gsnip-peer7.sh") >/dev/null 2>&1
PEER=$(grep -F ' @ffffffff Eve on mine too' "$W")
# csnip <verb> <text> <out>: the constitution's snippet filled.
csnip() {
  awk '/```sh/{n++; f=1; next} /```/{f=0} f && n == 1' "$C" | CV=$1 CX=$2 awk '
    function rl(s, a, b,   i) { i = index(s, a); return i ? substr(s, 1, i - 1) b substr(s, i + length(a)) : s }
    { $0 = rl($0, "<moved:|on:>", ENVIRON["CV"]); print rl($0, "<one line>", ENVIRON["CX"]) }' > "$3"
}
csnip 'moved:' 'gh:o/r#7 @0123abcd approved' "$T/gsnip-moved.sh"
csnip 'wait:' "gh:o/r#7 2026-11-13T11:00:00Z @0123abcd Or'\\''s review" "$T/gsnip-rehold.sh"
(cd "$T/armdir" && sh "$T/gsnip-moved.sh" && sh "$T/gsnip-rehold.sh") >/dev/null 2>&1
REHELD=$(tail -n 1 "$W")
printf '%s\n' "$REHELD" | grep -qE "^[0-9]+ armdir wait: gh:o/r#7 2026-11-13T11:00:00Z @0123abcd Or's review\$" \
  || { echo "FAIL: O-tag (c) -- want the re-held wait: line last, got: $REHELD"; exit 1; }
owned "$GCMD"
[ "$GRC" = 0 ] && [ "$GOUT" = "$REHELD" ] \
  || { echo "FAIL: O-tag (c) -- want rc 0 and only the re-held line; rc $GRC, got: $GOUT"; exit 1; }
owned "$(rl1 "$GBAD" '@<tag>' '@ffffffff')"
[ "$GRC" = 0 ] && [ -n "$PEER" ] && [ "$GOUT" = "$(printf '%s\n%s' "$(grep -F ' @ffffffff Eve review' "$W")" "$PEER")" ] \
  || { echo "FAIL: O-tag (c) -- the peer lost its wait on the same ref; rc $GRC, got: $GOUT"; exit 1; }

# (bad) the placeholder left in: nothing printed, rc 2, the watch is kept
owned "$GBAD"
[ "$GRC" = 2 ] && [ -z "$GOUT" ] \
  || { echo "FAIL: O-tag (bad) -- want rc 2, empty; rc $GRC: $GOUT"; exit 1; }

# (none) no worklog: rc 1, no stdout, no stderr -- the delete case
armhome gn
owned "$GCMD"
[ "$GRC" = 1 ] && [ -z "$GOUT" ] && [ ! -s "$T/gerr" ] \
  || { echo "FAIL: O-tag (none) -- want rc 1, silent; rc $GRC: $GOUT / $(cat "$T/gerr")"; exit 1; }

# (gone) no scripts/prelude.sh under the plugin root: rc nonzero with error
# text -- the keep case, never read as an empty read
mkdir -p "$T/noroot"
GGONE=$(rl1 "$(rl1 "$GLINE" '${CLAUDE_PLUGIN_ROOT}' "$T/noroot")" '@<tag>' '@0123abcd')
owned "$GGONE"
[ "$GRC" != 0 ] && [ -s "$T/gerr" ] \
  || { echo "FAIL: O-tag (gone) -- want rc nonzero with stderr; rc $GRC: $(cat "$T/gerr")"; exit 1; }

# --- O-window: the skill's one window line, root substituted like O-run. A
# `### Windows` time of 00:00 has always passed, so the first run is due at any
# hour and the second, in the same window, prints nothing.
WLINE=$(grep -F 'sh -c' "$O" | grep -F 'clutch_ops_due window')
[ "$(printf '%s\n' "$WLINE" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-window wants exactly one sh -c line running clutch_ops_due window, got: $WLINE"; exit 1; }
WCMD=$(subroot "$WLINE")
case "$WCMD" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-window -- plugin root left unsubstituted: $WCMD"; exit 1 ;;
esac
armhome w
mkdir -p "$HOME/.clutch"
printf '## Ops\n### Windows\n- 00:00\n' > "$HOME/.clutch/rituals.md"
W1=$(cd "$T/armdir" && sh -c "$WCMD" 2>&1); R1=$?
W2=$(cd "$T/armdir" && sh -c "$WCMD" 2>&1); R2=$?
[ "$R1" = 0 ] && [ "$W1" = due ] && [ "$R2" = 0 ] && [ -z "$W2" ] \
  || { echo "FAIL: O-window -- want due then nothing; rc $R1: $W1 / rc $R2: $W2"; exit 1; }

# --- O-brief: the skill's one brief line, root substituted like O-window. In a
# fresh HOME the first sweep of the day is due; the second, same day, is not.
BLINE=$(grep -F 'sh -c' "$O" | grep -F 'clutch_ops_due brief')
[ "$(printf '%s\n' "$BLINE" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-brief wants exactly one sh -c line running clutch_ops_due brief, got: $BLINE"; exit 1; }
BCMD=$(subroot "$BLINE")
case "$BCMD" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-brief -- plugin root left unsubstituted: $BCMD"; exit 1 ;;
esac
armhome b
mkdir -p "$HOME/.clutch"
B1=$(cd "$T/armdir" && sh -c "$BCMD" 2>&1); R1=$?
B2=$(cd "$T/armdir" && sh -c "$BCMD" 2>&1); R2=$?
[ "$R1" = 0 ] && [ "$B1" = due ] && [ "$R2" = 0 ] && [ -z "$B2" ] \
  || { echo "FAIL: O-brief -- want due then nothing; rc $R1: $B1 / rc $R2: $B2"; exit 1; }

# --- O-tablet: the skill's own claim, route and release lines. With no tablet
# inbox, (a)(b)(d) prove parity: no output, no file, no python3 started, with or
# without one on PATH; (e) is their positive control. (c)(f)(g) run the route
# template filled the way the prose says, against a real python3.
CL=$(grep -F 'tablet-inbox.sh" claim' "$O"); RL=$(grep -F 'tablet-inbox.sh" release' "$O")
[ "$(printf '%s\n' "$CL" | grep -c .)" = 1 ] && [ "$(printf '%s\n' "$RL" | grep -c .)" = 1 ] \
  || { echo "FAIL: O-tablet wants exactly one claim and one release line, got: $CL / $RL"; exit 1; }
CCMD=$(subroot "$(subroot "$CL")"); RCMD=$(subroot "$(subroot "$RL")")
nrb=$(awk '/^[ \t]*```sh/{n++; f=1; b[n] = ""; next} /^[ \t]*```/{f=0} f{b[n] = b[n] $0 "\n"}
  END {k = 0; for (i = 1; i <= n; i++) if (index(b[i], "tablet-inbox.sh\" route")) {k++; s = b[i]}
       printf "%s", s > out; print k}' out="$T/route.raw" "$O")
[ "$nrb" = 1 ] || { echo "FAIL: O-tablet wants exactly one sh block running route, got $nrb"; exit 1; }
subroot "$(cat "$T/route.raw")" > "$T/route.tpl"
case "$CCMD $RCMD $(cat "$T/route.tpl")" in
  *CLAUDE_PLUGIN_ROOT*) echo "FAIL: O-tablet -- plugin root left unsubstituted"; exit 1 ;;
esac
# $T/nopy holds only sh; $T/stubpy also holds a python3 that records it ran.
# Neither holds git, so the prelude's git block is skipped.
mkdir -p "$T/nopy" "$T/stubpy" "$T/tplain"
ln -s /bin/sh "$T/nopy/sh"; ln -s /bin/sh "$T/stubpy/sh"
printf '#!/bin/sh\n: > "%s/py-ran"\n' "$T" > "$T/stubpy/python3"
chmod +x "$T/stubpy/python3"
# tquiet <label> <pathdir> <cmd>: rc 0, no output, no python3, HOME listing unchanged.
tquiet() {
  rm -f "$T/py-ran"
  find "$HOME" | sort > "$T/tb"
  TO=$(cd "$T/tplain" && PATH="$T/$2" /bin/sh -c "$3" 2>&1); TR=$?
  find "$HOME" | sort > "$T/ta"
  [ "$TR" = 0 ] && [ -z "$TO" ] && [ ! -e "$T/py-ran" ] && cmp -s "$T/tb" "$T/ta" \
    || { echo "FAIL: O-tablet $1 -- rc $TR, python3 ran: $([ -e "$T/py-ran" ] && echo yes || echo no), output: $TO"; exit 1; }
}
armhome ta
tquiet "(a) claim, no ~/.clutch" stubpy "$CCMD"
armhome tb; mkdir "$HOME/.clutch"
tquiet "(b) claim, no inbox" stubpy "$CCMD"
tquiet "(b) release, no inbox" stubpy "$RCMD"
armhome td; mkdir "$HOME/.clutch"
tquiet "(d) claim, no python3" nopy "$CCMD"
tquiet "(d) release, no python3" nopy "$RCMD"
armhome te; mkdir -p "$HOME/.clutch/inbox/aipaper"; rm -f "$T/py-ran"
(cd "$T/tplain" && PATH="$T/stubpy" /bin/sh -c "$CCMD" >/dev/null 2>&1)
[ -e "$T/py-ran" ] || { echo "FAIL: O-tablet (e) -- an inbox did not reach the helper, so (a)(b) cannot bite"; exit 1; }

if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP: O-tablet (c)(f)(g)(h)(i)(j)(k) (no python3)"
else
  # tcap <case> [section] [note name] [todos JSON]: a fresh HOME holding one
  # invented capture, a focus file '# day', and the claim run; TF is the folder it printed.
  tcap() {
    armhome "$1"
    TC="$HOME/.clutch/inbox/aipaper/${2:-APP_PAPER}/${3:-Fixture}--abcd1234"
    mkdir -p "$TC" "$T/$1-work"
    printf '{"appType": "%s", "fileName": "%s", "format": "notebook", "pages": [{"file": "p00-pg000001.png", "pageId": "pg000001-x", "order": 0}], "todos": %s}\n' \
      "${2:-APP_PAPER}" "${3:-Fixture}" "${4:-[]}" > "$TC/note.json"
    printf '\211PNG\r\n\032\n' > "$TC/p00-pg000001.png"
    printf '# day\n' > "$T/$1-work/focus.md"
    TF=$(cd "$T/tplain" && sh -c "$CCMD" | python3 -c 'import json,sys; print(json.loads(sys.stdin.readline())["folder"])')
    [ -n "$TF" ] && [ -d "$TF" ] || { echo "FAIL: O-tablet ($1) -- the claim printed no folder: $TF"; exit 1; }
  }
  # troute <case> <bucket> [literal to drop] [pages_read literal to empty] [todo id]:
  # fill every placeholder of the route template (a todo id turns the item into a
  # typed task), then run it; output in TO, rc in TR.
  troute() {
    TW="$T/$1-work" TFD="$TF" TB="$2" TX="${3:-}" TP="${4:-}" TQ="${5:-}" TD=$(date +%Y-%m-%d) awk '
      function ra(s, a, b,   i, o) { o = ""; while ((i = index(s, a)) > 0) { o = o substr(s, 1, i - 1) b; s = substr(s, i + length(a)) } return o s }
      { if (ENVIRON["TX"] != "") $0 = ra($0, ENVIRON["TX"], "")
        if (ENVIRON["TP"] != "") $0 = ra($0, ENVIRON["TP"], "[]")
        if (ENVIRON["TQ"] != "") $0 = ra($0, "\"page_id\": \"<page>\"", "\"todo_id\": \"" ENVIRON["TQ"] "\"")
        $0 = ra($0, "<state dir>", ENVIRON["TW"]); $0 = ra($0, "<today" sq "s focus file>", ENVIRON["TW"] "/focus.md")
        $0 = ra($0, "<folder>", ENVIRON["TFD"]); $0 = ra($0, "<item>", "buy stamps")
        $0 = ra($0, "<task|note|action|idea>", "task"); $0 = ra($0, "<work|personal|unsure>", ENVIRON["TB"])
        $0 = ra($0, "<page>", "pg000001-x"); print ra($0, "<date>", ENVIRON["TD"]) }' sq="'" "$T/route.tpl" > "$T/$1-route.sh"
    grep -q '<[a-z|]*>\|<today' "$T/$1-route.sh" && { echo "FAIL: O-tablet ($1) -- a placeholder is left unfilled"; exit 1; }
    TO=$(cd "$T/tplain" && sh "$T/$1-route.sh" 2>&1); TR=$?
  }
  # (c) a personal item lands in personal.md only; the folder is retired.
  tcap tc; troute tc personal
  [ "$TR" = 0 ] && grep -qxF -- '- [ ] buy stamps' "$HOME/.clutch/personal.md" 2>/dev/null \
    && [ "$(cat "$T/tc-work/focus.md")" = '# day' ] && [ ! -e "$HOME/.clutch/captures.md" ] && [ ! -e "$TF" ] \
    || { echo "FAIL: O-tablet (c) -- rc $TR: $TO"; exit 1; }
  # (f) a page left out of pages_read holds the folder; nothing is filed.
  tcap tf; troute tf personal '' '["<page>"]'
  [ "$TR" = 0 ] && printf '%s\n' "$TO" | grep -qF '"status": "held"' && printf '%s\n' "$TO" | grep -qF 'not fully read' \
    && [ ! -e "$HOME/.clutch/personal.md" ] && [ -d "$TF" ] \
    || { echo "FAIL: O-tablet (f) -- rc $TR: $TO"; exit 1; }
  # (g) with no focus file and no state dir set, a work item files in personal.md marked work.
  tcap tg; troute tg work " --work-state-dir '<state dir>' --focus-file '<today's focus file>'"
  [ "$TR" = 0 ] && grep -qxF -- '- [ ] buy stamps (work)' "$HOME/.clutch/personal.md" 2>/dev/null \
    && [ "$(cat "$T/tg-work/focus.md")" = '# day' ] && [ ! -e "$TF" ] \
    || { echo "FAIL: O-tablet (g) -- rc $TR: $TO"; exit 1; }
  # (h) with a focus file, a work item lands under ## From the tablet; personal.md stays absent.
  tcap th; troute th work
  [ "$TR" = 0 ] && [ "$(cat "$T/th-work/focus.md")" = "$(printf '# day\n\n## From the tablet\n- [ ] buy stamps')" ] \
    && [ ! -e "$HOME/.clutch/personal.md" ] && [ ! -e "$TF" ] \
    || { echo "FAIL: O-tablet (h) -- rc $TR: $TO / $(cat "$T/th-work/focus.md")"; exit 1; }
  # (k) today's focus file set but not there yet: the work item waits in <state dir>/tablet.md
  # under today's date, the focus file is never created, and the folder is retired.
  tcap tk; rm "$T/tk-work/focus.md"; troute tk work
  [ "$TR" = 0 ] && [ "$(cat "$T/tk-work/tablet.md" 2>/dev/null)" = "$(printf '## %s\n- [ ] buy stamps' "$(date +%Y-%m-%d)")" ] \
    && [ ! -e "$T/tk-work/focus.md" ] && [ ! -e "$HOME/.clutch/personal.md" ] && [ ! -e "$TF" ] \
    && printf '%s\n' "$TO" | grep -qF '"waiting": ["buy stamps"]' \
    || { echo "FAIL: O-tablet (k) -- rc $TR: $TO"; exit 1; }
  # (i) a Daily capture's typed task goes through the template with its todo_id.
  tcap ti APP_DAILY day_2026_11_10 '[{"id": "t1", "content": "buy stamps", "isDelete": false, "day": 10, "month": 11, "year": 2026}]'
  troute ti personal '' '' t1
  [ "$TR" = 0 ] && grep -qF -- '- [ ] buy stamps' "$HOME/.clutch/personal.md" 2>/dev/null \
    && grep -qF '"t1"' "$HOME/.clutch/aipaper/ledger.json" && [ ! -e "$TF" ] \
    || { echo "FAIL: O-tablet (i) -- rc $TR: $TO"; exit 1; }
  # (j) a route refused every sweep (rc 2), with no release after it, ends the
  # capture in held/ once the claim count runs out; each sweep's lease is lapsed by hand.
  tcap tj; n=1
  while [ "$n" -le 5 ]; do
    troute tj nope
    [ "$TR" = 2 ] || { echo "FAIL: O-tablet (j) -- want rc 2 on sweep $n, got rc $TR: $TO"; exit 1; }
    touch -t 200001010000 "$TF"
    TO=$(cd "$T/tplain" && sh -c "$CCMD" 2>&1); n=$((n + 1))
  done
  printf '%s\n' "$TO" | grep -qF '"held": "not read"' && [ ! -e "$TF" ] \
    || { echo "FAIL: O-tablet (j) -- a repeated refusal never reached held/: $TO"; exit 1; }
fi

echo PASS
