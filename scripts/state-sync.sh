#!/bin/sh
# clutch state-sync.sh (opt-in): shares the last 7 days of ~/.clutch/worklog.md
# both ways, and rituals.md and review-conventions.md from the Mac to the
# cloud, through a private git repo the user cloned. On only while CLUTCH_SYNC
# (prelude.sh) names that clone. Mac role, the clone at ~/.clutch/sync: writes
# main, reads the claude/ branches. Cloud role, CLUTCH_SYNC_DIR: writes its own
# claude/ branch, reads main and the other claude/ branches.
# `state-sync.sh import` reads what the last fetch brought: no network,
# silent, rc 0. `state-sync.sh` fetches, imports, commits and pushes; when
# lines came in it prints the Worklog window, because the session start
# printed its block before this fetch. A failure is one "state-sync.sh:
# <reason>" line on stderr, rc 1. `state-sync.sh push`, for a cloud session's
# hooks, only commits and pushes; it fetches after a lost race, never imports.
# Plumbing only: no forced push, no branch deleted, and the clone's working
# tree, index and checked-out branch stay as they are.

die() { [ "$MODE" = import ] && exit 0; printf 'state-sync.sh: %s\n' "$1" >&2; exit 1; }
MODE=${1-}
case $MODE in '' | import | push) ;; *) die 'usage: state-sync.sh [import | push]' ;; esac
PRELUDE=$(dirname "$0")/prelude.sh
[ -f "$PRELUDE" ] && . "$PRELUDE" || die 'cannot read prelude.sh'
[ -n "$CLUTCH_SYNC" ] || die "no git clone at ${CLUTCH_SYNC_DIR:-$HOME/.clutch/sync}"
# An explicit GIT_DIR: git never walks up to another repo.
cd "$CLUTCH_SYNC" && GIT_DIR=$(pwd -P)/.git && T=$(mktemp -d) || die 'cannot start'
export GIT_DIR
trap 'rm -rf "$T"' EXIT
CLOUD=${CLUTCH_SYNC_DIR:-}
R=refs/remotes/origin
B="$HOME/.clutch"
LOCK=$GIT_DIR/clutch-import.lock

# pick <seen file>: the lines on stdin that may travel, once each and not in
# the seen file: worklog shape, no control character, 0 to 7 days old.
pick() {
  LC_ALL=C awk -v now="$(date +%s)" '
    !c { s[$0]; next }
    /^[0-9]+ [^ ]+ (moved:|on:|wait:) / && !/[[:cntrl:]]/ && $1 <= now && now - $1 < 604800 && !($0 in s) { s[$0]; print }' "$1" c=1 -
}

# M is main as last fetched; a cloud clone without that ref falls back to HEAD.
main_rev() {
  M=$R/main
  [ -z "$CLOUD" ] || git rev-parse -q --verify "$M^{commit}" >/dev/null || M=HEAD
}

take() { ( set -C; : > "$LOCK" ) 2>/dev/null; }

import() {
  main_rev
  if [ -n "$CLOUD" ]; then
    mkdir -p "$B" || return 0
    for f in rituals.md review-conventions.md; do
      git cat-file blob "$M:$f" > "$T/$f" 2>/dev/null || continue
      cmp -s "$T/$f" "$B/$f" || cp "$T/$f" "$B/$f"
    done
  fi
  # A claude/ branch last committed to over 7 days ago holds no live line, so
  # old branches cost nothing. One without a worklog.md reads as "missing".
  { [ -z "$CLOUD" ] || printf '%s\n' "$M:worklog.md"
    git for-each-ref --format='%(committerdate:unix) %(refname):worklog.md' "$R/claude" |
      awk -v now="$(date +%s)" 'now - $1 < 604800 { print $2 }'; } |
    git cat-file --batch > "$T/refs"
  # The lock covers read, compare and append, never the network. Busy: skip,
  # the next import reads the same refs. shortcut: a holder asleep for over 2
  # minutes, or runs that clear a killed run's lock at the same moment, can
  # repeat lines; use a pid when that shows up.
  take || { [ -z "$(find "$LOCK" -mmin +2 2>/dev/null)" ] || rm -f "$LOCK"; take; } || return 0
  L=$CLUTCH_WORKLOG
  [ -e "$L" ] || L=/dev/null
  if pick "$L" < "$T/refs" > "$T/cand" && LC_ALL=C sort -s -n -k1,1 "$T/cand" > "$T/new" && [ -s "$T/new" ]; then
    # shortcut: a late line lands below newer ones, so a beat can miss it
    # (120 s grace), and a wait: that was closed before it came shows open
    # until it ages out. Read the log in time order if that bites.
    # shortcut: one cat is one append up to its buffer (64 KB or more); split
    # the file when a bigger import can meet another writer.
    { [ -z "$(tail -c 1 "$L")" ] || echo; cat "$T/new"; } >> "$CLUTCH_WORKLOG"
  fi
  rm -f "$LOCK"
  [ ! -s "$T/new" ] || clutch_worklog_window
}
if [ "$MODE" = import ]; then
  # No transport is allowed, so not even a partial clone's lazy fetch runs.
  GIT_ALLOW_PROTOCOL=none; export GIT_ALLOW_PROTOCOL
  import >/dev/null 2>&1
  exit 0
fi

GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-$(git config core.sshCommand || echo ssh)} -o BatchMode=yes"
GIT_TERMINAL_PROMPT=0
export GIT_SSH_COMMAND GIT_TERMINAL_PROMPT
WAIT=20
# net <git args>: one network call, killed after WAIT seconds (merge.sh mgh).
net() {
  git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 "$@" </dev/null >"$T/err" 2>&1 &
  NET_P=$!
  ( n=0; while [ "$n" -lt "$WAIT" ]; do /bin/sleep 1; n=$((n + 1)); done; kill "$NET_P" ) >/dev/null 2>&1 &
  NET_K=$!
  wait "$NET_P" 2>/dev/null
  NET_RC=$?
  kill "$NET_K" 2>/dev/null
  wait "$NET_K" 2>/dev/null
  return "$NET_RC"
}
why() { grep -m 1 -E '^(fatal|error|remote| !)' "$T/err" || echo "no answer in $WAIT s"; }

# put <name> <file>: the file's bytes as <name> in the temporary index.
put() { H=$(git hash-object -w --stdin < "$2") && git update-index --add --cacheinfo "100644,$H,$1"; }

# build: the commit C for branch BR on the fetched tip. The temporary index
# starts as the parent's tree, so every other path stays; a file missing here
# keeps the parent's copy. Exits 0 when there is nothing to push.
build() {
  main_rev
  if [ -n "$CLOUD" ]; then
    [ -e "$CLUTCH_WORKLOG" ] || exit 0
    BR=$(git symbolic-ref -q HEAD)
    BR=${BR#refs/heads/}
    case $BR in
      claude/*) ;;
      *) ID=$GIT_DIR/clutch-sync-id
        # ln never replaces a file, so two first runs end with one id.
        [ -s "$ID" ] || { od -An -N4 -tx1 /dev/urandom | tr -d ' \n' > "$ID.$$"; ln "$ID.$$" "$ID" 2>/dev/null; rm -f "$ID.$$"; }
        [ -s "$ID" ] || return 1
        BR=claude/clutch-sync-$(cat "$ID") ;;
    esac
    # Not $M: its HEAD fallback is this very branch, and would drop its lines.
    git cat-file blob "$R/main:worklog.md" > "$T/main" 2>/dev/null || : > "$T/main"
    # Lines that only this branch holds stay: `push` has not imported them.
    : > "$T/old"
    [ -z "$(git ls-tree "$R/$BR" worklog.md 2>/dev/null)" ] || git cat-file blob "$R/$BR:worklog.md" > "$T/old" || return 1
    pick "$T/main" < "$T/old" > "$T/own" || return 1
    cat "$T/own" "$CLUTCH_WORKLOG" > "$T/all" && pick "$T/main" < "$T/all" > "$T/worklog.md" || return 1
    [ -s "$T/worklog.md" ] || exit 0
  else
    BR=main
    [ ! -e "$CLUTCH_WORKLOG" ] || pick /dev/null < "$CLUTCH_WORKLOG" > "$T/worklog.md" || return 1
  fi
  P=$(git rev-parse -q --verify "$R/$BR^{commit}") || { [ -n "$CLOUD" ] && P=$(git rev-parse -q --verify "$M^{commit}"); } || P=""
  GIT_INDEX_FILE=$T/index; export GIT_INDEX_FILE
  rm -f "$T/index"
  [ -z "$P" ] || git read-tree "$P" || return 1
  [ ! -e "$T/worklog.md" ] || put worklog.md "$T/worklog.md" || return 1
  if [ -z "$CLOUD" ]; then
    for f in rituals.md review-conventions.md; do
      [ ! -f "$B/$f" ] || put "$f" "$B/$f" || return 1
    done
  fi
  [ -e "$T/index" ] || exit 0
  TREE=$(git write-tree) || return 1
  [ -z "$P" ] || [ "$TREE" != "$(git rev-parse "$P^{tree}")" ] || exit 0
  # An empty C would turn the push below into a branch deletion.
  C=$(git -c user.name=clutch -c user.email=clutch@localhost commit-tree "$TREE" ${P:+-p "$P"} -m 'clutch state' </dev/null) && [ -n "$C" ]
}

# main* and not main: an exact refspec fails on a repo with no main yet. A
# fetch ends with 1 when another run moved a ref meanwhile: one more try.
# shortcut: both retries share these two rounds, so a run that meets both races
# fails loudly and the next run lands it; count them apart if that shows up.
for n in 1 2; do
  [ "$MODE$n" = push1 ] || net fetch -q origin "+refs/heads/main*:$R/main*" "+refs/heads/claude/*:$R/claude/*" ||
    { [ "$n$?" = 11 ] && continue; die "fetch failed: $(why)"; }
  [ "$MODE" = push ] || import 2>/dev/null
  build 2>"$T/err" || die "commit failed: $(head -n 1 "$T/err")"
  net push -q origin "$C:refs/heads/$BR" && exit 0
done
die "push failed: $(why)"
