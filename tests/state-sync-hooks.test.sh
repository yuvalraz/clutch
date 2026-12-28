#!/bin/sh
# State sync hook wiring: anchor.sh and stop.sh with and without a state-repo
# clone. The base side runs 092f58b's own scripts, staged from git history
# (FAIL when that commit is unreachable, never a skip). Both sides run from
# the same plugin path, a symlink with a space and a quote in its name, so
# printed paths compare as they are. In H1 to H6 state-sync.sh is a stub that
# logs its arguments; H7 to H10 run the real one against a bare repo on disk.
# No case asserts an elapsed time: "did not wait" means the hook returned while
# its run was still blocked.
# H1 off (no clone, or CLUTCH_SYNC_DIR naming no clone): same stdout, stderr,
#     rc, files and git calls as the base.
# H2 Mac anchor imports, then starts a run. H3 cloud anchor: import, push, 7
#     window lines and the command line. H4 stop.sh starts the run on every way
#     out and never waits for it. H5 it starts once per throttle window.
# H6 state-sync.sh missing: silent. H7 a line travels both ways, through the
# printed command too. H8 origin gone, or a clone that cannot import: silent,
# no waiting. H9 a cloud session's hooks alone deliver a landed commit. H10
# hooks with no git sign-in stay silent; a run by hand says so, the next lands.
# Hermetic: scratch HOME, ambient CLUTCH_* unset. Silent apart from PASS.
set -u
export CLUTCH_TITLE=off CLUTCH_POLL=off
unset NET_HOLD NET_DENY STUB_GATE CLUTCH_SYNC_DIR CLUTCH_PER_SESSION CLUTCH_PLAIN CLUTCH_STATE CLUTCH_WATCH CLUTCH_GUESS CLUTCH_INVESTIGATE CLUTCH_BEAT CLUTCH_HOST CLAUDE_PLUGIN_ROOT ORCA_TERMINAL_HANDLE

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
mkdir -p "$HOME" "$T/base" "$T/real" "$T/bin"
fail=0

git -C "$ROOT" archive "$BASE" scripts rules 2>/dev/null | tar -x -C "$T/base" 2>/dev/null
[ -f "$T/base/scripts/stop.sh" ] || { echo "FAIL: parity base $BASE not reachable from $ROOT"; exit 1; }
cp -R "$ROOT/scripts" "$ROOT/rules" "$T/real/"
cp -R "$T/real" "$T/new"
cp -R "$T/real" "$T/bare"
rm -f "$T/bare/scripts/state-sync.sh"
cat > "$T/new/scripts/state-sync.sh" <<'EOF'
printf 'run[%s]\n' "$*" >> "$STUB_LOG"
[ "${1:-}" = import ] && exit 0
n=0
while [ -n "${STUB_GATE:-}" ] && [ ! -e "$STUB_GATE" ] && [ "$n" -lt 600 ]; do sleep 0.1; n=$((n + 1)); done
echo end >> "$STUB_LOG.end"
EOF
REALGIT=$(command -v git)
# git as the hooks see it: every call logged. A network call waits for the file
# NET_HOLD when that is set, its pid in NET_HOLD.pid (under net()'s 20 s kill),
# and fails like a missing sign-in when NET_DENY is set.
cat > "$T/bin/git" <<EOF
#!/bin/sh
printf '%s\\n' "\$*" >> "\$GIT_LOG"
case " \$* " in
  *' fetch '* | *' push '*)
    if [ -n "\${NET_HOLD:-}" ]; then
      echo \$\$ >> "\$NET_HOLD.pid"
      n=0
      while [ ! -e "\$NET_HOLD" ] && [ "\$n" -lt 150 ]; do /bin/sleep 0.1; n=\$((n + 1)); done
    fi
    [ -z "\${NET_DENY:-}" ] || { echo 'fatal: could not read Username' >&2; exit 128; } ;;
esac
exec "$REALGIT" "\$@"
EOF
chmod +x "$T/bin/git"
STUB_LOG=$T/stub.log GIT_LOG=$T/git.log
export STUB_LOG GIT_LOG

ID=0123abcd-4567-89ab-cdef-0123456789ab
ANCHOR_IN="{\"session_id\":\"$ID\",\"source\":\"startup\"}"
STOP_IN="{\"session_id\":\"$ID\",\"stop_hook_active\":false,\"session_crons\":[]}"
W=$T/work
PLUG="$T/plug o'dir"
NOW=$(date +%s)

# plug <base|new|bare|real>: the side's plugin at $PLUG; new has the stub,
# bare has no state-sync.sh.
plug() { rm -f "$PLUG"; ln -s "$T/$1" "$PLUG"; }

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
# hook <anchor|stop> [VAR=val...]: run over $W as it is. Sets OUT RC ERR.
hook() {
  HK=$1
  shift
  if [ "$HK" = anchor ]; then HK_IN=$ANCHOR_IN; else HK_IN=$STOP_IN; fi
  : > "$STUB_LOG"
  : > "$STUB_LOG.end"
  : > "$GIT_LOG"
  OUT=$(cd "$W/w" && printf '%s' "$HK_IN" | env HOME="$W/home" PATH="$T/bin:$PATH" "$@" sh "$PLUG/scripts/$HK.sh" 2>"$T/err")
  RC=$?
  ERR=$(cat "$T/err")
}
# ran <n>: wait up to 60 s for n stub runs to end.
ran() {
  i=0
  while [ "$(grep -c end "$STUB_LOG.end")" -lt "$1" ] && [ "$i" -lt 600 ]; do sleep 0.1; i=$((i + 1)); done
}
calls() { tr '\n' ' ' < "$STUB_LOG"; }
eq() { [ "$2" = "$3" ] || { echo "FAIL: $1 -- [$2], want [$3]"; fail=1; }; }
has() { case $2 in *"$3"*) ;; *) echo "FAIL: $1 -- no [$3]"; fail=1 ;; esac; }
# printed: the command the anchor's State sync line in OUT names.
printed() { printf '%s\n' "$OUT" | sed -n 's/^State sync: run `\([^`]*\)`.*/\1/p'; }
# run <VAR=val...> <command...>: by hand in the work repo, Mac HOME unless given. Sets RC ERR.
run() {
  (cd "$W/w" && env HOME="$W/home" PATH="$T/bin:$PATH" "$@" >/dev/null 2>"$T/err")
  RC=$?
  ERR=$(cat "$T/err")
}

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
  : > "$STUB_LOG"
  run CLUTCH_SYNC_DIR="$W/state" sh -c "$(printed)"
  eq "H3 $watch printed command rc" "$RC" 0
  eq "H3 $watch printed command stderr" "$ERR" ""
  eq "H3 $watch printed command calls" "$(calls)" "run[] "
done

# --- H4: stop.sh starts the run on every way out, without waiting
for leg in fx_repo:git fx_wait:git fx_ops:git fx_repo:plain; do
  build "${leg%:*}" "${leg#*:}"; fresh; hook stop
  OFF=$OUT
  fresh; clone "$W/home/.clutch/sync"; rm -f "$T/gate"; hook stop STUB_GATE="$T/gate"
  eq "H4 $leg returns before the run ends" "$(cat "$STUB_LOG.end")" ""
  : > "$T/gate"
  eq "H4 $leg stdout" "$OUT" "$OFF"
  eq "H4 $leg rc" "$RC" 0
  eq "H4 $leg stderr" "$ERR" ""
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
# A start rewrites the stamp before it forks, so an untouched mark means none.
echo mark > "$W/state/.git/clutch-sync-stamp"
hook stop CLUTCH_SYNC_DIR="$W/state"
eq "H5 second stdout" "$OUT" "$OFF"
eq "H5 second starts nothing" "$(cat "$W/state/.git/clutch-sync-stamp")" mark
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

# --- H7 to H10: the real state-sync.sh, a bare origin, the Mac in $W/home and
# a cloud session in $W/cloud with its clone at $W/state.
plug real
# world: a fresh $W; origin holds no commit yet, the Mac has cloned it.
world() {
  settle
  build fx_repo git
  fresh
  git init -q --bare "$W/origin"
  git --git-dir="$W/origin" symbolic-ref HEAD refs/heads/main
  git clone -q "$W/origin" "$W/home/.clutch/sync" 2>/dev/null
  mkdir -p "$W/cloud/.clutch"
}
cclone() { git clone -q "$W/origin" "$W/state" 2>/dev/null; }
chook() { hook "$@" HOME="$W/cloud" CLUTCH_SYNC_DIR="$W/state"; }
# settle: wait until no hook or background run from $PLUG is left.
settle() {
  i=0
  while ps -Ao args= | grep -F "$PLUG/scripts/" | grep -qv grep && [ "$i" -lt 600 ]; do sleep 0.1; i=$((i + 1)); done
}
# line <home> <text>: a moved: line in that side's worklog.
line() { printf '%s proj moved: %s\n' "$(date +%s)" "$2" >> "$1/.clutch/worklog.md"; }
# shared: every worklog line on origin, all branches.
shared() {
  git --git-dir="$W/origin" for-each-ref --format='%(refname)' refs/heads |
    while read -r r; do git --git-dir="$W/origin" show "$r:worklog.md"; done 2>/dev/null
}
# held <name> names a fresh gate for one hook's network call; blocked <label>
# then checks the hook is back while that call still waits, and lets it go.
held() {
  HOLD=$T/hold.$1
  rm -f "$HOLD" "$HOLD.pid"
}
blocked() {
  i=0
  while [ ! -s "$HOLD.pid" ] && [ "$i" -lt 600 ]; do sleep 0.1; i=$((i + 1)); done
  [ -s "$HOLD.pid" ] && kill -0 "$(head -n 1 "$HOLD.pid")" 2>/dev/null ||
    { echo "FAIL: $1 -- the hook did not return before its network call ended"; fail=1; }
  : > "$HOLD"
  settle
}

# --- H7: a line each way
world
line "$W/home" 'from the mac'
hook stop
settle
has "H7 origin" "$(shared)" 'from the mac'
cclone
chook anchor
settle
has "H7 cloud block" "$OUT" 'moved: from the mac'
CMD=$(printed)
line "$W/cloud" 'from the cloud'
run HOME="$W/cloud" CLUTCH_SYNC_DIR="$W/state" sh -c "$CMD"
eq "H7 cloud command rc" "$RC" 0
eq "H7 cloud command stderr" "$ERR" ""
run sh "$PLUG/scripts/state-sync.sh"
eq "H7 mac run rc" "$RC" 0
hook anchor
settle
has "H7 mac block" "$OUT" 'moved: from the cloud'
plug base
hook anchor
has "H7 $BASE mac block" "$OUT" 'moved: from the cloud'
plug real

# --- H8: origin gone
world
line "$W/home" 'stays local'
mv "$W/origin" "$W/gone"
for h in anchor stop; do
  rm -f "$W/home/.clutch/sync/.git/clutch-sync-stamp"
  held "$h"
  hook "$h" NET_HOLD="$HOLD"
  eq "H8 $h rc" "$RC" 0
  eq "H8 $h stderr" "$ERR" ""
  [ "$h" != anchor ] || has "H8 anchor block" "$OUT" 'moved: stays local'
  blocked "H8 $h"
done
# A clone git cannot read: the import fails, the rest of the anchor prints.
mkdir -p "$W/broken/.git" && : > "$W/broken/.git/HEAD"
hook anchor CLUTCH_SYNC_DIR="$W/broken"
settle
eq "H8 broken clone rc" "$RC" 0
eq "H8 broken clone stderr" "$ERR" ""
has "H8 broken clone block" "$OUT" 'moved: stays local'
has "H8 broken clone tag" "$OUT" 'Session tag: @0123abcd'

# --- H9: the hooks alone deliver a landed commit
world
line "$W/home" 'seed'
run sh "$PLUG/scripts/state-sync.sh"
cclone
chook anchor
settle
chook stop
settle
sleep 1
git -C "$W/w" commit -q --allow-empty -m 'cloud work'
chook stop
settle
has "H9 cloud branch" "$(shared)" "landed 'cloud work'"
run sh "$PLUG/scripts/state-sync.sh"
run sh "$PLUG/scripts/state-sync.sh"
eq "H9 mac run rc" "$RC" 0
eq "H9 in the Mac log once" "$(grep -cF "landed 'cloud work'" "$W/home/.clutch/worklog.md")" 1

# --- H10: the same, but git in the hooks cannot sign in
world
line "$W/home" 'seed'
run sh "$PLUG/scripts/state-sync.sh"
cclone
line "$W/cloud" 'cloud line'
BEFORE=$(git --git-dir="$W/origin" for-each-ref)
# h10 <leg> <anchor|stop>: one hook that cannot sign in.
h10() {
  held "$1"
  chook "$2" NET_HOLD="$HOLD" NET_DENY=1
  eq "H10 $1 rc" "$RC" 0
  eq "H10 $1 stderr" "$ERR" ""
  [ "$2" != stop ] || eq "H10 $1 stdout" "$OUT" ""
  blocked "H10 $1"
}
h10 anchor anchor
rm -f "$W/state/.git/clutch-sync-stamp"
h10 stop1 stop
sleep 1
git -C "$W/w" commit -q --allow-empty -m 'cloud work'
h10 stop2 stop
eq "H10 nothing new on origin" "$(git --git-dir="$W/origin" for-each-ref)" "$BEFORE"
run HOME="$W/cloud" CLUTCH_SYNC_DIR="$W/state" NET_DENY=1 sh "$PLUG/scripts/state-sync.sh"
eq "H10 by hand, no sign-in rc" "$RC" 1
eq "H10 by hand, no sign-in lines" "$(grep -c . "$T/err")" 1
has "H10 by hand, no sign-in" "$ERR" 'state-sync.sh: fetch failed: '
run HOME="$W/cloud" CLUTCH_SYNC_DIR="$W/state" sh "$PLUG/scripts/state-sync.sh"
eq "H10 by hand rc" "$RC" 0
has "H10 by hand, the branch" "$(shared)" "landed 'cloud work'"
settle

[ "$fail" -eq 0 ] || exit 1
echo PASS
