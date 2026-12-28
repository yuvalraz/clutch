#!/bin/sh
# State sync hook wiring: anchor.sh and stop.sh with and without a state-repo
# clone. The base side runs 092f58b's own scripts, staged from git history
# (FAIL when that commit is unreachable, never a skip). Both sides run from
# the same plugin path, so printed paths compare as they are. state-sync.sh is
# a stub that logs its arguments.
# H1 off (no clone, or CLUTCH_SYNC_DIR naming no clone): same stdout, stderr,
#     rc, files and git calls as the base.
# H2 Mac anchor imports, then starts a run. H3 cloud anchor: import, push, 7
#     window lines and the command line. H4 stop.sh starts the run on every way
#     out and never waits for it. H5 it starts once per throttle window.
# H6 state-sync.sh missing: silent.
# Hermetic: scratch HOME, ambient CLUTCH_* unset. Silent apart from PASS.
set -u
export CLUTCH_TITLE=off CLUTCH_POLL=off
unset CLUTCH_SYNC_DIR CLUTCH_PER_SESSION CLUTCH_PLAIN CLUTCH_STATE CLUTCH_WATCH CLUTCH_GUESS CLUTCH_INVESTIGATE CLUTCH_BEAT CLUTCH_HOST CLAUDE_PLUGIN_ROOT ORCA_TERMINAL_HANDLE

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BASE=092f58b
T=$(mktemp -d) || exit 1
trap 'chmod -R u+rwx "$T" 2>/dev/null; rm -rf "$T"' EXIT
HOME=$T/home
GIT_CEILING_DIRECTORIES=$T
GIT_CONFIG_NOSYSTEM=1
GIT_CONFIG_GLOBAL=/dev/null
export HOME GIT_CEILING_DIRECTORIES GIT_CONFIG_NOSYSTEM GIT_CONFIG_GLOBAL
mkdir -p "$HOME" "$T/base" "$T/new" "$T/bin"
fail=0

git -C "$ROOT" archive "$BASE" scripts rules 2>/dev/null | tar -x -C "$T/base" 2>/dev/null
[ -f "$T/base/scripts/stop.sh" ] || { echo "FAIL: parity base $BASE not reachable from $ROOT"; exit 1; }
cp -R "$ROOT/scripts" "$ROOT/rules" "$T/new/"
cat > "$T/new/scripts/state-sync.sh" <<'EOF'
printf 'run[%s]\n' "$*" >> "$STUB_LOG"
[ "${1:-}" = import ] || { [ -z "${STUB_SLEEP:-}" ] || sleep "$STUB_SLEEP"; echo end >> "$STUB_LOG.end"; }
EOF
REALGIT=$(command -v git)
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "$GIT_LOG"\nexec "%s" "$@"\n' "$REALGIT" > "$T/bin/git"
chmod +x "$T/bin/git"
STUB_LOG=$T/stub.log GIT_LOG=$T/git.log
export STUB_LOG GIT_LOG

ID=0123abcd-4567-89ab-cdef-0123456789ab
ANCHOR_IN="{\"session_id\":\"$ID\",\"source\":\"startup\"}"
STOP_IN="{\"session_id\":\"$ID\",\"stop_hook_active\":false,\"session_crons\":[]}"
W=$T/work
PLUG=$T/plug
NOW=$(date +%s)

# plug <base|new|bare>: the side's plugin at $PLUG; bare = new without state-sync.sh.
plug() {
  rm -rf "$PLUG"
  if [ "$1" = base ]; then cp -R "$T/base" "$PLUG"; else cp -R "$T/new" "$PLUG"; fi
  [ "$1" != bare ] || rm -f "$PLUG/scripts/state-sync.sh"
}

mkrepo() {
  git -C "$1" init -q
  git -C "$1" config user.email t@t
  git -C "$1" config user.name t
  git -C "$1" commit -q --allow-empty -m seed
}
fx_repo() { [ "$2" = git ] && mkrepo "$1/w"; return 0; }
fx_landed() {
  mkdir -p "$1/w/.clutch"
  H1=-
  if [ "$2" = git ]; then
    mkrepo "$1/w"
    H1=$(git -C "$1/w" rev-parse HEAD)
    git -C "$1/w" commit -q --allow-empty -m 'landed thing'
    printf '%s %s\n' "$H1" "$((NOW - 2000))" > "$1/w/.clutch/worklog-head"
  fi
  printf 'start %s\nbase %s\nstop %s\n' "$((NOW - 3000))" "$H1" "$((NOW - 2000))" > "$1/w/.clutch/session-state"
}
fx_wait() {
  fx_repo "$@"
  printf '%s proj wait: gh:o/r#1 b1 @0123abcd pr one\n' "$((NOW - 100))" > "$1/home/.clutch/worklog.md"
}
fx_ops() {
  fx_repo "$@"
  mkdir -p "$1/home/.clutch/watch" && printf 'last %s\n' "$((NOW - 600))" > "$1/home/.clutch/watch/0123abcd.beat"
}
fx_full() {
  fx_repo "$@"
  for i in 1 2 3 4 5 6 7 8 9 10; do
    printf '%s proj moved: line %s\n' "$NOW" "$i" >> "$1/home/.clutch/worklog.md"
  done
}

# build <fixture-fn> <git|plain>: a fresh fixture at $T/fx.
build() {
  rm -rf "$T/fx"
  mkdir -p "$T/fx/home/.clutch" "$T/fx/w"
  "$1" "$T/fx" "$2"
}
clone() { git init -q "$1"; }

dump() {
  (cd "$W" && find . -name .git -prune -o -print | LC_ALL=C sort | while IFS= read -r f; do
    if [ -f "$f" ]; then
      printf 'F %s\n' "$f"
      sed -E -e 's/[0-9]{9,}/N/g' -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}/D/g' "$f"
    else
      printf 'D %s\n' "$f"
    fi
  done)
}

fresh() {
  chmod -R u+rwx "$W" 2>/dev/null
  rm -rf "$W"
  cp -pR "$T/fx" "$W"
}
# hook <anchor|stop> [VAR=val...]: run over $W as it is. Sets OUT RC ERR SECS.
hook() {
  HK=$1
  shift
  if [ "$HK" = anchor ]; then HK_IN=$ANCHOR_IN; else HK_IN=$STOP_IN; fi
  : > "$STUB_LOG"
  : > "$STUB_LOG.end"
  : > "$GIT_LOG"
  HK_T=$(date +%s)
  OUT=$(cd "$W/w" && printf '%s' "$HK_IN" | env HOME="$W/home" PATH="$T/bin:$PATH" "$@" sh "$PLUG/scripts/$HK.sh" 2>"$T/err")
  RC=$?
  SECS=$(($(date +%s) - HK_T))
  ERR=$(cat "$T/err")
}
# ran <n>: wait up to 10 s for n background runs to end.
ran() {
  i=0
  while [ "$(grep -c end "$STUB_LOG.end")" -lt "$1" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
}
calls() { tr '\n' ' ' < "$STUB_LOG"; }
eq() { [ "$2" = "$3" ] || { echo "FAIL: $1 -- [$2], want [$3]"; fail=1; }; }

# --- H1: off parity with the base
h1() {
  H1_L=$1 H1_F=$2 H1_K=$3
  shift 3
  build "$H1_F" "$H1_K"
  mkdir -p "$T/fx/home/notclone/.git"
  for h in anchor stop; do
    plug base; fresh; hook "$h" "$@"
    BO=$OUT BR=$RC BE=$ERR BD=$(dump) BG=$(cat "$GIT_LOG")
    plug new; fresh; hook "$h" "$@"
    [ "$OUT" = "$BO" ] || { echo "FAIL: H1 $H1_L $h -- stdout differs from $BASE"; fail=1; }
    eq "H1 $H1_L $h rc" "$RC" "$BR"
    eq "H1 $H1_L $h stderr" "$ERR" "$BE"
    [ "$(dump)" = "$BD" ] || { echo "FAIL: H1 $H1_L $h -- files differ from $BASE"; fail=1; }
    eq "H1 $H1_L $h git calls" "$(cat "$GIT_LOG")" "$BG"
    eq "H1 $H1_L $h state-sync calls" "$(calls)" ""
  done
}
for fx in fx_repo fx_landed fx_wait fx_ops; do
  h1 "$fx/git" "$fx" git
  h1 "$fx/plain" "$fx" plain
done
h1 "no-clone dir" fx_repo git CLUTCH_SYNC_DIR="$W/home/notclone"
# The block fixtures are not vacuous.
plug new
build fx_wait git; fresh; hook stop
case "$OUT" in *'no watch. Arm one now'*) ;; *) echo "FAIL: control -- no watch block"; fail=1 ;; esac
build fx_ops git; fresh; hook stop
case "$OUT" in *'no beat. Arm one now'*) ;; *) echo "FAIL: control -- no beat block"; fail=1 ;; esac

# --- H2: Mac anchor
plug new
build fx_full git; fresh; hook anchor
OFF=$OUT
fresh; clone "$W/home/.clutch/sync"; hook anchor
ran 1
eq "H2 calls" "$(calls)" "run[import] run[] "
eq "H2 output" "$OUT" "$OFF"
eq "H2 rc" "$RC" 0

# --- H3: cloud anchor
for watch in on off; do
  fresh; clone "$W/state"; hook anchor CLUTCH_SYNC_DIR="$W/state" CLUTCH_WATCH="$watch"
  ran 1
  eq "H3 $watch calls" "$(calls)" "run[import] run[push] "
  eq "H3 $watch window lines" "$(printf '%s\n' "$OUT" | grep -c ' moved: line ')" 7
  eq "H3 $watch command lines" "$(printf '%s\n' "$OUT" | grep -c '^State sync: run `sh ')" 1
  BEFORE=$(printf '%s\n' "$OUT" | grep -B1 '^State sync: run ' | head -n 1)
  if [ "$watch" = on ]; then
    eq "H3 line before" "$BEFORE" "Session tag: @0123abcd"
  else
    eq "H3 watch off tag lines" "$(printf '%s\n' "$OUT" | grep -c '^Session tag:')" 0
  fi
done

# --- H4: stop.sh starts the run on every way out, without waiting
for leg in fx_repo:git fx_wait:git fx_ops:git fx_repo:plain; do
  build "${leg%:*}" "${leg#*:}"; fresh; hook stop
  OFF=$OUT
  fresh; clone "$W/home/.clutch/sync"; hook stop STUB_SLEEP=5
  eq "H4 $leg stdout" "$OUT" "$OFF"
  eq "H4 $leg rc" "$RC" 0
  eq "H4 $leg stderr" "$ERR" ""
  [ "$SECS" -le 2 ] || { echo "FAIL: H4 $leg -- took $SECS s"; fail=1; }
  case $leg in
    fx_wait:*) case "$OUT" in *'no watch. Arm one now'*) ;; *) echo "FAIL: H4 -- no watch block"; fail=1 ;; esac ;;
    fx_ops:*) case "$OUT" in *'no beat. Arm one now'*) ;; *) echo "FAIL: H4 -- no beat block"; fail=1 ;; esac ;;
  esac
  ran 1
  eq "H4 $leg calls" "$(calls)" "run[] "
done
if [ "$(id -u)" != 0 ]; then
  build fx_repo git; fresh; clone "$W/home/.clutch/sync"
  chmod a-w "$W/home/.clutch/sync/.git"
  hook stop
  sleep 1
  eq "H4 read-only .git calls" "$(calls)" ""
  eq "H4 read-only .git rc" "$RC" 0
  eq "H4 read-only .git stderr" "$ERR" ""
fi

# --- H5: two turn ends, one run
build fx_repo git; fresh; hook stop
OFF=$OUT
fresh; clone "$W/state"
hook stop CLUTCH_SYNC_DIR="$W/state"
ran 1
eq "H5 first stdout" "$OUT" "$OFF"
eq "H5 first calls" "$(calls)" "run[push] "
hook stop CLUTCH_SYNC_DIR="$W/state"
sleep 1
eq "H5 second stdout" "$OUT" "$OFF"
eq "H5 second calls" "$(calls)" ""

# --- H6: state-sync.sh missing beside the hooks
plug bare
build fx_full git
for h in anchor stop; do
  for role in home/.clutch/sync state; do
    fresh; hook "$h"
    BO=$OUT BR=$RC BE=$ERR
    fresh; clone "$W/$role"
    if [ "$role" = state ]; then hook "$h" CLUTCH_SYNC_DIR="$W/state"; else hook "$h"; fi
    eq "H6 $h $role stdout" "$OUT" "$BO"
    eq "H6 $h $role rc" "$RC" "$BR"
    eq "H6 $h $role stderr" "$ERR" "$BE"
  done
done

[ "$fail" -eq 0 ] || exit 1
echo PASS
