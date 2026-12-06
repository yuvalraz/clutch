#!/bin/sh
# clutch status: read-only report. Prints facts; mutates nothing; always exits 0.
# Optional $1 '@<tag8>': judge the session's state in .clutch/s/<tag8>/ when
# that folder exists, neither it nor .clutch/s is a symlink, and neither
# CLUTCH_PER_SESSION=off nor CLUTCH_WATCH=off; else the folder-wide state.
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)

echo "clutch status"

if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/../rules/constitution.md" ]; then
  echo "  constitution: present"
else
  echo "  constitution: not found beside this script; reinstall is the one fix"
fi

STATUS_GIT=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && STATUS_GIT=1
if [ "$STATUS_GIT" = 1 ] || { [ "${CLUTCH_HOST:-}" = codex ] && [ -n "${CLUTCH_CODEX_ROOT:-}" ]; }; then
  if [ "$STATUS_GIT" = 1 ]; then
  ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
  echo "  git substrate: present ($ROOT)"

  EX=$(git rev-parse --git-path info/exclude 2>/dev/null)
  case "$EX" in /*) ;; *) EX="$ROOT/$EX" ;; esac
  if [ -f "$EX" ] && grep -qxF '.clutch/' "$EX" 2>/dev/null; then
    echo "  exclude: .clutch/ is excluded from git"
  else
    echo "  exclude: not written yet; the first hook write adds it"
  fi
  else
    ROOT=$CLUTCH_CODEX_ROOT
    echo "  plain-folder substrate: present ($ROOT)"
  fi

  C="$ROOT/.clutch"
  # SD: the folder holding the session state judged below; .clutch itself
  # unless a valid tag names this session's own real folder.
  SD=$C
  if [ "${CLUTCH_HOST:-}" = codex ]; then
    # Only scripts/codex.py supplies this validated current-session path.
    # Missing state stays missing; never fall back to a Claude/peer session.
    SD=${CLUTCH_CODEX_STATE_DIR:-}
    if [ -z "$SD" ]; then
      echo "  Codex session state: unavailable; no fallback selected"
      exit 0
    fi
    echo "  Codex session state: $SD"
  else
  case ${1:-} in
    @?*)
      ST8=${1#@}
      # Spelled-out class: a range like A-Z matches é under a UTF-8 /bin/sh.
      case $ST8 in
        ?????????* | *[!0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-]*) ;;
        *) [ "${CLUTCH_PER_SESSION:-}" = off ] || [ "${CLUTCH_WATCH:-}" = off ] || [ -L "$C/s" ] ||
          [ -L "$C/s/$ST8" ] || [ ! -d "$C/s/$ST8" ] || SD="$C/s/$ST8" ;;
      esac
      ;;
  esac
  fi
  if [ -d "$C" ] && { [ ! -x "$C" ] || [ ! -r "$C" ]; }; then
    # [ -f ] is false for every file in a dir it cannot search; stay quiet.
    echo "  stop hook: .clutch present but not readable"
  elif [ "${CLUTCH_HOST:-}" = codex ] && [ ! -e "$SD" ]; then
    echo "  stop hook: no state for this Codex session yet"
  elif [ -d "$C" ]; then
    S="$SD/session-state"
    if [ -f "$S" ]; then
      LAST=$(grep '^stop ' "$S" 2>/dev/null | tail -n 1 | cut -d' ' -f2)
      NSTOP=$(grep -c '^stop ' "$S" 2>/dev/null)
      EMITS=$(grep -c '^emit ' "$S" 2>/dev/null)
      # grep -c prints nothing only when it cannot read the file.
      if [ -z "$NSTOP" ]; then
        echo "  stop hook: state present but unreadable"
      elif [ ! -w "$SD" ]; then
        # Appends still land; the temp-file-plus-mv rewriters and creates fail.
        echo "  stop hook: .clutch not writable; some hooks cannot record"
      elif [ ! -w "$S" ]; then
        echo "  stop hook: state present but not writable; hooks cannot record"
      elif [ "$NSTOP" = 0 ]; then
        echo "  stop hook: not fired yet in this state"
      else
        case "$LAST" in
          ''|*[!0-9]*) echo "  stop hook: state present but unreadable" ;;
          *) echo "  stop hook: fired in this state (stop events recorded: $NSTOP)" ;;
        esac
      fi
      if [ -n "$EMITS" ]; then
        echo "  bell: $EMITS of 2 emissions used this state"
      else
        echo "  bell: unknown while the state is unreadable"
      fi
    elif [ -e "$S" ] || [ -L "$S" ]; then
      echo "  stop hook: session-state present but not a file"
    elif [ ! -w "$SD" ]; then
      echo "  stop hook: .clutch not writable; hooks cannot record"
    else
      echo "  stop hook: no session state in this repo yet"
    fi
    if [ -f "$SD/sprint-start" ]; then
      SP=$(head -n 1 "$SD/sprint-start" 2>/dev/null)
      echo "  sprint: active ('${SP#* }')"
    else
      echo "  sprint: none active"
    fi
    THREAD_DIR=$C
    [ "${CLUTCH_HOST:-}" != codex ] || THREAD_DIR=$SD
    if [ -f "$THREAD_DIR/breadcrumb" ]; then
      echo "  thread: $(head -n 1 "$THREAD_DIR/breadcrumb" 2>/dev/null)"
    else
      echo "  thread: no breadcrumb yet"
    fi
  elif [ -e "$C" ] || [ -L "$C" ]; then
    # A regular file or a dangling symlink: hooks cannot make the dir.
    echo "  stop hook: .clutch present but not a directory"
  else
    echo "  hooks: no .clutch state here. If sessions ran in this repo since install, /plugin list shows whether clutch is enabled"
  fi
else
  echo "  git substrate: absent; the anchor and bell degrade by design here"
fi
W="$HOME/.clutch/worklog.md"
if [ -f "$W" ] && [ -w "$W" ]; then
  echo "  worklog: writable ($W)"
elif [ ! -e "$HOME/.clutch" ]; then
  echo "  worklog: missing; the first write makes it and ~/.clutch, which starts a brain"
elif [ ! -e "$W" ] && [ ! -L "$W" ] && [ -d "$HOME/.clutch" ] && [ -w "$HOME/.clutch" ] && [ -x "$HOME/.clutch" ]; then
  echo "  worklog: missing; the first write makes it"
else
  echo "  worklog: unwritable ($W)"
fi
exit 0
