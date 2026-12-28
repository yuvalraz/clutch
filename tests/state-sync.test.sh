#!/bin/sh
# State sync (opt-in): scripts/state-sync.sh shares the worklog and the rule
# files through a private git repo, and prelude.sh holds its switch
# (CLUTCH_SYNC), its background start (clutch_sync_start) and the window size.
# S1-S28 drive the script's command line against a bare repo on disk, with a
# git shim first on PATH that logs its arguments and can land a rival commit,
# fail or hang. Every S case runs under sh and dash, S4-S6 also under zsh in
# sh mode. Scratch homes and repos only; nothing leaves this machine.
set -u
unset CLUTCH_SYNC_DIR CLUTCH_INVESTIGATE CLUTCH_HOST CLUTCH_PLAIN CLAUDE_PLUGIN_ROOT \
  GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_SSH_COMMAND GIT_ASKPASS

HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d) || exit 1
T=$(cd "$T" && pwd -P) || exit 1
trap 'chmod -R u+rwx "$T" 2>/dev/null; rm -rf "$T"' EXIT
HOME=$T/home
GIT_CONFIG_GLOBAL=/dev/null
GIT_CONFIG_NOSYSTEM=1
GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export HOME GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM \
  GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
REAL=$(command -v git) || exit 1
mkdir -p "$HOME" "$T/scripts" "$T/fast" "$T/shim"
cp "$HERE/../scripts/prelude.sh" "$T/scripts/"
cp "$HERE/../scripts/prelude.sh" "$T/fast/"
# A missing script is left missing: the cases then fail on what they assert.
if [ -f "$HERE/../scripts/state-sync.sh" ]; then
  cp "$HERE/../scripts/state-sync.sh" "$T/scripts/"
  sed 's/^WAIT=20$/WAIT=2/' "$HERE/../scripts/state-sync.sh" > "$T/fast/state-sync.sh"
fi
P=$T/scripts/prelude.sh
S=$T/scripts/state-sync.sh
NOW=$(date +%s)
fail=0
cd "$T" || exit 1

cat > "$T/shim/git" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$GITLOG"
printf '%s\n' "$*" >> "$ALLLOG"
sub='' skip=0
for a; do
  if [ "$skip" = 1 ]; then skip=0; continue; fi
  case $a in -c) skip=1 ;; -*) ;; *) sub=$a; break ;; esac
done
# rival: another writer lands a commit on origin's main.
rival() {
  (
    GIT_DIR=$SHIM_ORIGIN GIT_INDEX_FILE=$SHIM_MARK.index
    export GIT_DIR GIT_INDEX_FILE
    rm -f "$GIT_INDEX_FILE"
    p=$("$REAL" rev-parse -q --verify refs/heads/main) && "$REAL" read-tree "$p"
    n=rival-$$
    h=$(echo "$n" | "$REAL" hash-object -w --stdin)
    "$REAL" update-index --add --cacheinfo "100644,$h,$n"
    c=$("$REAL" commit-tree "$("$REAL" write-tree)" ${p:+-p "$p"} -m rival)
    "$REAL" update-ref refs/heads/main "$c"
  )
}
case $sub in
  push)
    case ${SHIM_PUSH-} in
      once) [ -e "$SHIM_MARK" ] || { : > "$SHIM_MARK"; rival; } ;;
      always) rival ;;
    esac ;;
  fetch)
    case ${SHIM_FETCH-} in
      hang) exec /bin/sleep 30 ;;
      once1) [ -e "$SHIM_MARK" ] || { : > "$SHIM_MARK"; echo 'error: cannot lock ref' >&2; exit 1; } ;;
      all1) echo 'error: cannot lock ref' >&2; exit 1 ;;
      all128) echo 'fatal: no route' >&2; exit 128 ;;
    esac ;;
  commit-tree)
    case ${SHIM_CT-} in
      fail) echo 'fatal: boom' >&2; exit 128 ;;
      empty) exit 0 ;;
    esac ;;
esac
exec "$REAL" "$@"
EOF
chmod +x "$T/shim/git"
SPATH=$T/shim:$PATH

bad() { echo "FAIL: $SHN $*"; fail=1; }
# same <label> <expected> <actual>
same() { [ "$2" = "$3" ] || bad "$1 -- want [$2] got [$3]"; }

# world <name>: a fresh bare origin, a Mac home and a cloud home.
world() {
  W=$T/$SHN/$1
  O=$W/o.git MH=$W/mac CH=$W/cloud CL=$W/clone MC=$W/mac/.clutch/sync
  ML=$MH/.clutch/worklog.md CLOG=$CH/.clutch/worklog.md
  mkdir -p "$MH/.clutch" "$CH/.clutch"
  "$REAL" init -q --bare "$O"
  "$REAL" --git-dir="$O" symbolic-ref HEAD refs/heads/main
  : > "$W/git.log"
}
mclone() { "$REAL" clone -q "$O" "$MC" 2>/dev/null; }
cclone() { "$REAL" clone -q "$@" "file://$O" "$CL" 2>/dev/null; }
og() { "$REAL" --git-dir="$O" "$@"; }
tip() { og rev-parse -q --verify "refs/heads/$1" 2>/dev/null; }
show() { og cat-file blob "refs/heads/$1:$2" 2>/dev/null; }
refs() { og for-each-ref --format='%(refname) %(objectname)'; }
# put_origin <branch> <base branch or ''> [<name> <content file>]...: commit on
# origin, on top of the branch, else of <base>, else with no parent.
put_origin() {
  PO_B=$1 PO_F=$2
  shift 2
  PO_P=$(tip "$PO_B") || PO_P=""
  [ -n "$PO_P" ] || [ -z "$PO_F" ] || PO_P=$(tip "$PO_F")
  rm -f "$W/fixture.index"
  [ -z "$PO_P" ] || GIT_INDEX_FILE=$W/fixture.index og read-tree "$PO_P"
  while [ $# -ge 2 ]; do
    PO_H=$(og hash-object -w --stdin < "$2")
    GIT_INDEX_FILE=$W/fixture.index og update-index --add --cacheinfo "100644,$PO_H,$1"
    shift 2
  done
  PO_T=$(GIT_INDEX_FILE=$W/fixture.index og write-tree)
  og update-ref "refs/heads/$PO_B" "$(og commit-tree "$PO_T" ${PO_P:+-p "$PO_P"} -m fixture)"
}
# line <age in seconds> <text>
line() { printf '%s repo moved: %s\n' "$((NOW - $1))" "$2"; }
count() { if [ -f "$2" ]; then grep -c -- "$1" "$2" || :; else echo 0; fi; }

# The script as each side runs it, with any leading VAR=value arguments.
mac() {
  env HOME="$MH" PATH="$SPATH" REAL="$REAL" GITLOG="$W/git.log" ALLLOG="$T/$SHN/all.log" \
    SHIM_ORIGIN="$O" SHIM_MARK="$W/mark" "$@"
}
cloud() { mac HOME="$CH" CLUTCH_SYNC_DIR="$CL" "$@"; }
# r <mac|cloud> [VAR=value...] [-- <script>] <args...>: sets OUT, ERR, RC and
# truncates the git log first.
r() {
  R_SIDE=$1
  shift
  R_ENV=""
  while [ $# -gt 0 ]; do
    case $1 in *=*) R_ENV="$R_ENV $1"; shift ;; *) break ;; esac
  done
  R_S=$S
  [ "${1-}" != -- ] || { R_S=$2; shift 2; }
  : > "$W/git.log"
  OUT=$($R_SIDE $R_ENV $SH "$R_S" "$@" 2>"$W/err")
  RC=$?
  ERR=$(cat "$W/err")
}
quiet_ok() { same "$1 rc" 0 "$RC"; same "$1 stdout" '' "$OUT"; same "$1 stderr" '' "$ERR"; }
# one_error <label> <prefix>: rc 1 and exactly one stderr line with the prefix.
one_error() {
  same "$1 rc" 1 "$RC"
  same "$1 stderr lines" 1 "$(printf '%s\n' "$ERR" | grep -c .)"
  case $ERR in "$2"*) ;; *) bad "$1 stderr -- want [$2...] got [$ERR]" ;; esac
}
pushes() { count ' push -q origin ' "$W/git.log"; }
fetches() { count ' fetch -q origin ' "$W/git.log"; }
# until_file <path>: wait up to 10 seconds for a background run's marker.
until_file() {
  UF=0
  while [ ! -s "$1" ] && [ "$UF" -lt 100 ]; do sleep 0.1; UF=$((UF + 1)); done
  [ -s "$1" ]
}
old_stamp() { date -v-"$1"M +%Y%m%d%H%M 2>/dev/null || date -d "$1 minutes ago" +%Y%m%d%H%M; }
# snapshot <clone>: what a run must leave alone (P6).
snapshot() {
  cat "$1/.git/HEAD"
  "$REAL" -C "$1" for-each-ref refs/heads
  cksum < "$1/.git/index"
  find "$1" -path "$1/.git" -prune -o -type f -exec cksum {} + | sort
  "$REAL" -C "$1" --no-optional-locks status --porcelain
}

s1_s3() {
  world s1; mclone
  line 100 one > "$ML"
  echo 'ritual a' > "$MH/.clutch/rituals.md"
  r mac
  quiet_ok S1
  same 'S1 files on main' 'rituals.md worklog.md' "$(og ls-tree --name-only main 2>/dev/null | tr '\n' ' ' | sed 's/ $//')"
  same 'S1 worklog' "$(cat "$ML")" "$(show main worklog.md)"
  same 'S1 rituals' 'ritual a' "$(show main rituals.md)"
  S3_T=$(tip main)
  r mac
  quiet_ok 'S3 unchanged'
  same 'S3 main unchanged' "$S3_T" "$(tip main)"
  rm -f "$MH/.clutch/rituals.md"
  r mac
  quiet_ok 'S3 rituals removed'
  same 'S3 main after removal' "$S3_T" "$(tip main)"

  world s2
  echo readme > "$W/readme"
  line 700000 ancient > "$W/old"
  put_origin main '' README.md "$W/readme" worklog.md "$W/old"
  S2_B=$(og rev-parse main:README.md)
  mclone
  { line 700000 mac-ancient; line 500000 recent; line 100 now; } > "$ML"
  r mac
  quiet_ok S2
  same 'S2 README blob' "$S2_B" "$(og rev-parse -q --verify main:README.md)"
  same 'S2 worklog' "$({ line 500000 recent; line 100 now; })" "$(show main worklog.md)"
}

s4_s6() {
  world s4
  echo readme > "$W/readme"
  put_origin main '' README.md "$W/readme"
  mclone
  line 300 alpha > "$ML"
  echo 'ritual a' > "$MH/.clutch/rituals.md"
  echo 'review a' > "$MH/.clutch/review-conventions.md"
  r mac
  quiet_ok 'S4 first Mac run'
  og update-ref refs/heads/claude/x/task-1 refs/heads/main 2>/dev/null
  cclone --depth 1 --single-branch -b claude/x/task-1
  line 200 bravo >> "$ML"
  r mac
  quiet_ok 'S4 second Mac run'
  r cloud import
  quiet_ok 'S4 import'
  same 'S4 import brings what the clone held' 1 "$(count ' alpha$' "$CLOG")"
  same 'S4 import brings no newer line' 0 "$(count ' bravo$' "$CLOG")"
  r cloud push
  quiet_ok 'S4 push'
  same 'S4 push makes no network call' '0 0' "$(pushes) $(fetches)"
  r cloud
  same 'S4 run rc' 0 "$RC"
  case $OUT in *'moved: bravo'*) ;; *) bad "S4 run prints the new line -- got [$OUT] [$ERR]" ;; esac
  same 'S4 new line once' 1 "$(count ' bravo$' "$CLOG")"
  for f in rituals.md review-conventions.md; do
    cmp -s "$MH/.clutch/$f" "$CH/.clutch/$f" || bad "S4 $f not copied"
  done

  line 100 charlie >> "$CLOG"
  S6_R=$(refs)
  S6_C=$(snapshot "$CL")
  r cloud
  quiet_ok 'S5 cloud run'
  same 'S6 only the cloud branch moved' 'refs/heads/claude/x/task-1' \
    "$( { echo "$S6_R"; refs; } | sort | uniq -u | cut -d' ' -f1 | sort -u)"
  same 'S6 cloud clone unchanged' "$S6_C" "$(snapshot "$CL")"
  S6_R=$(refs)
  S6_C=$(snapshot "$MC")
  r mac
  same 'S5 first Mac run rc' 0 "$RC"
  case $OUT in *'moved: charlie'*) ;; *) bad "S5 Mac run prints the cloud line -- got [$OUT] [$ERR]" ;; esac
  same 'S6 only main moved' 'refs/heads/main' \
    "$( { echo "$S6_R"; refs; } | sort | uniq -u | cut -d' ' -f1 | sort -u)"
  same 'S6 Mac clone unchanged' "$S6_C" "$(snapshot "$MC")"
  r mac
  quiet_ok 'S5 second Mac run'
  same 'S5 cloud line once on the Mac' 1 "$(count ' charlie$' "$ML")"
}

s7_s10() {
  world s7
  echo readme > "$W/readme"
  put_origin main '' README.md "$W/readme"
  cclone
  line 200 one > "$CLOG"
  r cloud
  quiet_ok 'S7 first run'
  line 100 two >> "$CLOG"
  r cloud
  quiet_ok 'S7 second run'
  S7_B=$(og for-each-ref --format='%(refname:short)' refs/heads/claude)
  same 'S7 one fallback branch' 1 "$(printf '%s\n' "$S7_B" | grep -cE '^claude/clutch-sync-[0-9a-f]{8}$')"
  same 'S7 two commits on main' 2 "$(og rev-list --count "main..$S7_B" 2>/dev/null)"

  world s8
  echo 'ritual main' > "$W/rit"
  put_origin main '' rituals.md "$W/rit"
  mclone
  cclone
  echo 'ritual main' > "$MH/.clutch/rituals.md"
  r cloud
  quiet_ok 'S8 first cloud run'
  same 'S8 copied when missing' 'ritual main' "$(cat "$CH/.clutch/rituals.md" 2>/dev/null)"
  echo 'ritual cloud' > "$CH/.clutch/rituals.md"
  line 100 one > "$CLOG"
  S8_B=$(og rev-parse main:rituals.md)
  r cloud
  quiet_ok 'S8 cloud run after the edit'
  r mac
  same 'S8 Mac run rc' 0 "$RC"
  same 'S8 Mac file' 'ritual main' "$(cat "$MH/.clutch/rituals.md")"
  same 'S8 main blob' "$S8_B" "$(og rev-parse main:rituals.md)"
  same 'S8 cloud file restored' 'ritual main' "$(cat "$CH/.clutch/rituals.md" 2>/dev/null)"

  world s9
  mclone
  line 100 one > "$ML"
  r mac
  og update-ref refs/heads/claude/copy refs/heads/main 2>/dev/null
  S9_B=$(cksum < "$ML")
  r mac
  quiet_ok 'S9 run'
  r mac import
  quiet_ok 'S9 import'
  same 'S9 log unchanged' "$S9_B" "$(cksum < "$ML")"

  world s10
  echo dummy > "$W/dummy"
  put_origin claude/orphan '' dummy.txt "$W/dummy"
  mclone
  r mac
  quiet_ok 'S10 run'
  r mac import
  quiet_ok 'S10 import'
  [ ! -e "$ML" ] || bad 'S10 a log appeared'
}

s11_s12() {
  world s11
  U=$(printf 'two \342\200\224 caf\303\251')
  {
    printf '%s repo did: wrong-verb\n' "$((NOW - 100))"
    line 691200 eight-days
    line -3600 future
    printf '%s repo moved: has\ttab\n' "$((NOW - 100))"
    printf '%s repo moved: has-cr\r\n' "$((NOW - 100))"
    line 100 "$U"
    line 200 first
  } > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  mclone
  "$REAL" -C "$MC" fetch -q origin
  r mac import
  quiet_ok S11
  { line 200 first; line 100 "$U"; } > "$W/want"
  cmp -s "$W/want" "$ML" || bad "S11 log -- got [$(cat "$ML" 2>/dev/null)]"

  world s12
  line 100 remote > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  mclone
  printf '%s' "$(line 200 local)" > "$ML"
  r mac import
  quiet_ok S12
  { line 200 local; line 100 remote; } > "$W/want"
  cmp -s "$W/want" "$ML" || bad "S12 log -- got [$(cat "$ML")]"
}

s13_s14() {
  world s13
  mclone
  line 100 one > "$ML"
  mv "$O" "$O.away"
  r mac
  one_error S13 'state-sync.sh: fetch failed: '
  same 'S13 stdout' '' "$OUT"
  r mac import
  quiet_ok 'S13 import'

  world s14
  mclone
  line 100 one > "$ML"
  S14_A=$(date +%s)
  r mac SHIM_FETCH=hang -- "$T/fast/state-sync.sh"
  S14_D=$(($(date +%s) - S14_A))
  one_error S14 'state-sync.sh: fetch failed: '
  case $ERR in *'no answer in 2 s') ;; *) bad "S14 reason -- got [$ERR]" ;; esac
  [ "$S14_D" -le 10 ] || bad "S14 took $S14_D s"
}

s15_s16() {
  world s15
  mclone
  line 300 one > "$ML"
  r mac
  line 200 two >> "$ML"
  r mac SHIM_PUSH=once
  quiet_ok 'S15 one rival'
  og ls-tree --name-only main | grep -q '^rival-' || bad 'S15 rival file gone'
  same 'S15 rival commit stays' 1 "$(og log --format=%s main | grep -c '^rival$')"
  same 'S15 own line landed' 1 "$(show main worklog.md | grep -c ' two$')"
  line 100 three >> "$ML"
  r mac SHIM_PUSH=always
  one_error 'S15 rival every time' 'state-sync.sh: push failed: '
  r mac
  quiet_ok 'S15 next run'
  same 'S15 next run lands' 1 "$(show main worklog.md | grep -c ' three$')"

  world s16
  mclone
  line 300 one > "$ML"
  r mac
  line 200 two >> "$ML"
  S16_T=$(tip main)
  for leg in fail empty; do
    r mac SHIM_CT="$leg"
    one_error "S16 $leg" 'state-sync.sh: commit failed'
    same "S16 $leg no push" 0 "$(pushes)"
    same "S16 $leg main" "$S16_T" "$(tip main)"
  done
  # Root reads a 000 file, so this leg proves nothing there.
  if [ "$(id -u)" != 0 ]; then
    line 100 remote > "$W/log"
    put_origin claude/a '' worklog.md "$W/log"
    S16_L=$(cksum < "$ML")
    chmod 000 "$ML"
    r mac
    one_error 'S16 unreadable' 'state-sync.sh: commit failed'
    same 'S16 unreadable no push' 0 "$(pushes)"
    same 'S16 unreadable main' "$S16_T" "$(tip main)"
    r mac import
    quiet_ok 'S16 unreadable import'
    chmod 644 "$ML"
    same 'S16 import added nothing' "$S16_L" "$(cksum < "$ML")"
  fi
}

# S17: over every git call the script made under this shell.
s17() {
  A=$T/$SHN/all.log
  grep -q ' push -q origin ' "$A" 2>/dev/null || bad 'S17 no push was logged'
  same 'S17 forbidden push arguments' '' \
    "$(grep -E '(^| )push ' "$A" 2>/dev/null | grep -E -- ' (--force|-f|--delete|--mirror)( |=|$)| \+| :')"
  same 'S17 forbidden commands' '' \
    "$(grep -E '^(-c [^ ]+ )*(checkout|switch|reset|clean|stash|branch|update-ref)( |$)' "$A" 2>/dev/null)"
}

s18_s19() {
  world s18
  i=0
  while [ "$i" -lt 300 ]; do i=$((i + 1)); line 500 "remote-$i"; done > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  mclone
  line 900 seed > "$ML"
  for a in 1 2 3 4; do
    ( i=0; while [ "$i" -lt 25 ]; do i=$((i + 1)); line 100 "local-$a-$i" >> "$ML"; sleep 0.01; done ) &
  done
  for i in 1 2 3 4 5 6 7 8; do ( mac $SH "$S" import >/dev/null 2>&1 ) & done
  wait
  same 'S18 line count' 401 "$(count . "$ML")"
  same 'S18 no line twice' '' "$(sort "$ML" | uniq -d | head -n 3)"
  same 'S18 local lines' 100 "$(count ' local-' "$ML")"
  same 'S18 remote lines' 300 "$(count ' remote-' "$ML")"
  same 'S18 whole lines' 0 "$(grep -cvE '^[0-9]+ repo moved: (seed|local-[0-9]+-[0-9]+|remote-[0-9]+)$' "$ML")"

  world s19
  line 100 remote > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  mclone
  K=$MC/.git/clutch-import.lock
  : > "$K"
  r mac import
  quiet_ok 'S19 new lock'
  same 'S19 nothing imported' 0 "$(count ' remote$' "$ML")"
  [ -f "$K" ] || bad 'S19 the new lock is gone'
  touch -t "$(old_stamp 5)" "$K"
  r mac import
  quiet_ok 'S19 old lock'
  same 'S19 imported' 1 "$(count ' remote$' "$ML")"
  [ ! -e "$K" ] || bad 'S19 the old lock stayed'
}

s20() {
  for leg in none hollow worktree; do
    world "s20-$leg"
    case $leg in
      hollow) mkdir -p "$MC/.git" ;;
      worktree)
        "$REAL" init -q "$W/main-repo"
        "$REAL" -C "$W/main-repo" commit -q --allow-empty -m seed
        "$REAL" -C "$W/main-repo" worktree add -q "$MC" -b linked >/dev/null 2>&1 ;;
    esac
    line 100 one > "$ML"
    S20_B=$(find "$MH" -exec ls -ld {} + | cksum)
    r mac
    one_error "S20 $leg" 'state-sync.sh: no git clone at '
    r mac import
    quiet_ok "S20 $leg import"
    same "S20 $leg no file written" "$S20_B" "$(find "$MH" -exec ls -ld {} + | cksum)"
  done
}

no_network() { same "$1 network calls" '' "$(grep -E ' (fetch|push|ls-remote)( |$)|^(fetch|push|ls-remote)( |$)' "$W/git.log")"; }
s21() {
  world s21
  line 200 remote > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  mclone
  r mac import
  quiet_ok S21
  no_network S21
  same 'S21 imported' 1 "$(count ' remote$' "$ML")"

  world s21p
  echo readme > "$W/readme"
  put_origin main '' README.md "$W/readme"
  og config uploadpack.allowFilter true
  "$REAL" clone -q --filter=blob:none "file://$O" "$MC" 2>/dev/null
  line 100 unfetched > "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  "$REAL" -C "$MC" fetch -q origin
  missing() { "$REAL" -C "$MC" rev-list --objects --all --missing=print 2>/dev/null | grep -c '^?'; }
  S21_N=$(missing)
  [ "$S21_N" -gt 0 ] || bad 'S21 the fixture has no missing object'
  r mac import
  quiet_ok 'S21 blobless'
  no_network 'S21 blobless'
  same 'S21 missing objects unchanged' "$S21_N" "$(missing)"
}

s22() {
  for leg in empty readme old; do
    world "s22-$leg"
    echo readme > "$W/readme"
    line 700000 ancient > "$W/old"
    case $leg in
      readme) put_origin main '' README.md "$W/readme" ;;
      old) put_origin main '' worklog.md "$W/old" ;;
    esac
    mclone
    cclone
    S22_R=$(refs)
    r mac
    quiet_ok "S22 $leg Mac"
    r cloud
    quiet_ok "S22 $leg cloud"
    same "S22 $leg origin unchanged" "$S22_R" "$(refs)"
  done
}

s23() {
  world s23
  mkdir -p "$MC/.git" "$CL/.git"
  : > "$MC/.git/HEAD"
  : > "$CL/.git/HEAD"
  printf 'echo "$#:$*" >> "%s"\n' "$W/started" > "$W/stub"
  # The slow run waits for the gate, so a start that returns first did not wait.
  printf 'n=0; while [ ! -e "%s" ] && [ "$n" -lt 600 ]; do sleep 0.1; n=$((n + 1)); done\necho done > "%s"\n' "$W/gate" "$W/slept" > "$W/slow"
  line 300 one > "$ML"
  touch -t "$(old_stamp 1)" "$ML"
  # start <mac|cloud> <stub>: what a hook does; OUT is all it printed.
  start() { OUT=$($1 $SH -c '. "$1"; clutch_sync_start "$2"' sh "$P" "$2" 2>&1); }
  starts() { count . "$W/started"; }
  start mac "$W/stub"
  same 'S23 first call prints nothing' '' "$OUT"
  until_file "$W/started" || bad 'S23 first call started nothing'
  same 'S23 no argument' '0:' "$(cat "$W/started" 2>/dev/null)"
  start mac "$W/stub"
  sleep 1
  same 'S23 second call starts nothing' 1 "$(starts)"
  line 1 two >> "$ML"
  start mac "$W/stub"
  i=0
  while [ "$(starts)" != 2 ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
  same 'S23 a new log line starts it' 2 "$(starts)"
  : > "$W/started"
  start cloud "$W/stub"
  until_file "$W/started" || bad 'S23 cloud call started nothing'
  same 'S23 cloud pushes only' '1:push' "$(cat "$W/started" 2>/dev/null)"
  rm -f "$MC/.git/clutch-sync-stamp"
  start mac "$W/slow"
  [ ! -e "$W/slept" ] || bad 'S23 the start waited for the run'
  : > "$W/gate"
  until_file "$W/slept" || bad 'S23 the slow run did not finish'

  i=0
  while [ "$i" -lt 10 ]; do i=$((i + 1)); line 100 "w$i"; done > "$ML"
  same 'S23 window 7' 7 "$(mac $SH -c '. "$1"; clutch_worklog_window 7' sh "$P" | grep -c .)"
  same 'S23 window default' 8 "$(mac $SH -c '. "$1"; clutch_worklog_window' sh "$P" | grep -c .)"
}

s24() {
  world s24
  mclone
  r mac bogus
  one_error S24 'state-sync.sh: usage: state-sync.sh [import | push]'
  same 'S24 stderr' 'state-sync.sh: usage: state-sync.sh [import | push]' "$ERR"
  same 'S24 no git call' '' "$(cat "$W/git.log")"
}

s25() {
  world s25
  echo readme > "$W/readme"
  put_origin main '' README.md "$W/readme"
  og update-ref refs/heads/claude/x/t1 refs/heads/main
  mclone
  cclone -b claude/x/t1
  B=claude/x/t1
  held() { show "$B" worklog.md | sed 's/.* //' | tr '\n' ' ' | sed 's/ $//'; }
  line 600 c > "$CLOG"
  r cloud
  quiet_ok 'S25 setup'
  r cloud push
  quiet_ok 'S25 nothing new'
  same 'S25 nothing new, no network' '0 0' "$(pushes) $(fetches)"

  line 500 news > "$ML"
  r mac
  line 400 d >> "$CLOG"
  r cloud push
  quiet_ok 'S25 main has news'
  same 'S25 one push, no fetch' '1 0' "$(pushes) $(fetches)"
  same 'S25 no import' 0 "$(count ' news$' "$CLOG")"
  # c is on main by now, but a push does not fetch, so the branch still has it.
  same 'S25 branch before the lost race' 'c d' "$(held)"

  { show "$B" worklog.md; line 300 f; } > "$W/other"
  put_origin "$B" '' worklog.md "$W/other"
  line 200 e > "$CLOG"
  r cloud push
  quiet_ok 'S25 another container'
  same 'S25 push, fetch, push' '2 1' "$(pushes) $(fetches)"
  same 'S25 branch holds both' 'd f e' "$(held)"

  CL=$W/single
  cclone --single-branch -b "$B"
  line 100 g > "$CLOG"
  r cloud push
  quiet_ok 'S25 single branch'
  same 'S25 single branch, one push' 1 "$(pushes)"
  same 'S25 branch keeps all its lines' 'd f e g' "$(held)"

  S25_H=$(og rev-parse "$B:worklog.md" 2>/dev/null)
  S25_O=$CL/.git/objects/$(printf '%s' "$S25_H" | cut -c1-2)/$(printf '%s' "$S25_H" | cut -c3-)
  [ -f "$S25_O" ] || bad 'S25 the fixture has no loose blob to remove'
  rm -f "$S25_O"
  line 50 h >> "$CLOG"
  r cloud push
  one_error 'S25 missing blob' 'state-sync.sh: commit failed'
  same 'S25 missing blob, no push' 0 "$(pushes)"
}

s26() {
  world s26
  echo readme > "$W/readme"
  put_origin main '' README.md "$W/readme"
  mclone
  cclone
  line 900 first > "$CLOG"
  ( cloud $SH "$S" push >/dev/null 2>&1 ) &
  ( cloud $SH "$S" push >/dev/null 2>&1 ) &
  wait
  same 'S26 one fallback branch' 1 "$(og for-each-ref refs/heads/claude | grep -c 'claude/clutch-sync-')"
  # The hook's run, with a marker so the round can wait for its end.
  printf 'sh "%s" "$@"\necho done > "%s"\n' "$S" "$W/bg-done" > "$W/hook"
  for i in 1 2 3 4 5; do
    line $((800 - i)) "mac-$i" >> "$ML"
    r mac
    line $((700 - i)) "cloud-$i" >> "$CLOG"
    rm -f "$W/bg-done"
    : > "$W/git.log"
    cloud $SH -c '. "$1"; clutch_sync_start "$2"' sh "$P" "$W/hook"
    OUT=$(cloud $SH "$S" 2>"$W/err")
    RC=$?
    same "S26 round $i rc ($(cat "$W/err"))" 0 "$RC"
    case $OUT in *"moved: mac-$i"*) ;; *) bad "S26 round $i prints the Mac's line -- got [$OUT]" ;; esac
    until_file "$W/bg-done" || bad "S26 round $i the hook's run did not end"
  done
  r mac
  same 'S26 last Mac run rc' 0 "$RC"
  for i in 1 2 3 4 5; do
    same "S26 cloud-$i once on main" 1 "$(show main worklog.md | grep -c " cloud-$i\$")"
  done
  same 'S26 no line twice on the Mac' '' "$(sort "$ML" | uniq -d)"
  same 'S26 no line twice in the cloud' '' "$(sort "$CLOG" | uniq -d)"
  same 'S26 no lock left' '' "$(find "$CL/.git" "$MC/.git" -name '*.lock')"
}

s27() {
  for leg in once1 all1 all128; do
    world "s27-$leg"
    mclone
    line 200 news > "$W/log"
    put_origin claude/a '' worklog.md "$W/log"
    line 100 mine > "$ML"
    r mac SHIM_FETCH="$leg"
    case $leg in
      once1)
        same 'S27 once rc' 0 "$RC"
        case $OUT in *'moved: news'*) ;; *) bad "S27 news printed -- got [$OUT] [$ERR]" ;; esac
        same 'S27 line pushed' 1 "$(show main worklog.md | grep -c ' mine$')" ;;
      all1)
        one_error 'S27 every fetch 1' 'state-sync.sh: fetch failed: '
        same 'S27 two fetches' 2 "$(fetches)" ;;
      all128)
        one_error 'S27 every fetch 128' 'state-sync.sh: fetch failed: '
        same 'S27 one fetch' 1 "$(fetches)" ;;
    esac
  done
}

# S28: synced lines arrive out of time order. A wait: newer than a late moved:
# stays open, one older than it closes; with sync off the file order rules.
s28() {
  world s28
  mclone
  line 3600 'gh:o/r#1 first round' > "$W/log"
  line 100 'gh:o/r#2 merged' >> "$W/log"
  put_origin claude/a '' worklog.md "$W/log"
  { printf '%s repo wait: gh:o/r#2 b round\n' "$((NOW - 3600))"
    printf '%s repo wait: gh:o/r#1 b round\n' "$((NOW - 100))"; } > "$ML"
  r mac
  same 'S28 rc' 0 "$RC"
  same 'S28 imported' 2 "$(count ' moved: gh:o/r#' "$ML")"
  S28_L='. "$1"; clutch_open_loops'
  same 'S28 open waits' "$((NOW - 100)) repo wait: gh:o/r#1 b round" "$(mac $SH -c "$S28_L" sh "$P")"
  same 'S28 sync off' '' "$(mac CLUTCH_SYNC_DIR="$W/none" $SH -c "$S28_L" sh "$P")"
}

# The shells run side by side, each in its own folder, to keep the suite fast.
PIDS=""
for SHN in sh dash zsh; do
  case $SHN in
    zsh) SH='zsh --emulate sh' ;;
    *) SH=$SHN ;;
  esac
  command -v "$SHN" >/dev/null 2>&1 || continue
  mkdir -p "$T/$SHN"
  (
    trap - EXIT
    s4_s6
    if [ "$SHN" != zsh ]; then
      s1_s3; s7_s10; s11_s12; s13_s14; s15_s16; s18_s19; s20; s21; s22; s23; s24; s25; s26; s27; s28
      s17
    fi
    exit "$fail"
  ) &
  PIDS="$PIDS $!"
done
for p in $PIDS; do wait "$p" || fail=1; done

[ "$fail" -eq 0 ] || exit 1
exit 0
