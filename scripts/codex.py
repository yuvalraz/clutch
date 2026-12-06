#!/usr/bin/env python3
"""Codex boundary for the shared Clutch scripts; Python 3 standard library only."""
import argparse
from contextlib import contextmanager
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import signal
import subprocess
import sys
import time

PLUGIN = Path(__file__).resolve().parents[1]
SCRIPTS = PLUGIN / "scripts"
HOOKS = {"SessionStart": "anchor.sh", "PreToolUse": "hot-pause.sh",
         "UserPromptSubmit": "heartbeat.sh", "Stop": "stop.sh"}
GEARS = {"espresso", "craft", "ballmer", "freefall", "ferment"}


class Unavailable(Exception):
    """A host/state contract cannot be established; never use legacy fallback."""


def clean_environment():
    env = dict(os.environ)
    for key in list(env):
        if key.startswith("CLUTCH_CODEX_") or key == "CLUTCH_HOST":
            del env[key]
    return env


def git_output(*args):
    result = subprocess.run(["git", *args], capture_output=True, text=True,
                            timeout=5, check=False)
    return result.stdout.strip() if result.returncode == 0 else ""


class Session:
    def __init__(self, session_id=None):
        self.id = session_id if session_id is not None else os.environ.get("CODEX_THREAD_ID")
        if not isinstance(self.id, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,200}", self.id):
            raise Unavailable("current CODEX_THREAD_ID or explicit --session-id is required")
        self.key = hashlib.sha256(("codex:" + self.id).encode()).hexdigest()
        self.tag = "@" + self.key[:8]
        git_root = git_output("rev-parse", "--show-toplevel")
        self.git = bool(git_root)
        self.root = Path(git_root).resolve() if git_root else Path.cwd().resolve()
        self.substrate = self.git or (os.environ.get("CLUTCH_PLAIN") != "off" and
                                     self.root not in (Path("/"), Path.home().resolve()))
        self.pool = self.root / ".clutch"
        self.directory = self.pool / "codex" / self.key

    def validate(self):
        if not self.substrate:
            raise Unavailable("this folder is not a Clutch state substrate")
        for path in (self.pool, self.pool / "codex", self.directory):
            if path.is_symlink() or (path.exists() and not path.is_dir()):
                raise Unavailable("unsafe Clutch state directory: " + str(path))
        if self.directory.is_dir():
            for path in self.directory.iterdir():
                if path.is_symlink() or not path.is_file():
                    raise Unavailable("unsafe Clutch session entry: " + str(path))

    def active(self):
        try:
            self.validate()
            if self.git or self.directory.is_dir():
                return True
            if (self.pool / "tempo").is_file():
                return True
            legacy = self.pool / "session-state"
            return legacy.is_file() and legacy.read_bytes()[:6] == b"start "
        except (Unavailable, OSError):
            return False

    def prepare(self):
        self.validate()
        self.directory.mkdir(parents=True, exist_ok=True)
        self.validate()
        if self.git:
            exclude = git_output("rev-parse", "--git-path", "info/exclude")
            if exclude:
                path = Path(exclude)
                if not path.is_absolute():
                    path = Path.cwd() / path
                text = path.read_text() if path.is_file() else ""
                if ".clutch/" not in text.splitlines():
                    path.parent.mkdir(parents=True, exist_ok=True)
                    with path.open("a") as stream:
                        stream.write(("\n" if text and not text.endswith("\n") else "") + ".clutch/\n")

    def env(self, state=False):
        env = clean_environment()
        env.update(CLUTCH_HOST="codex", CLUTCH_CODEX_STATE_DIR=str(self.directory),
                   CLUTCH_CODEX_ROOT=str(self.root), CLUTCH_CODEX_KEY=self.key,
                   CLUTCH_CODEX_STATE_ACTIVE="1" if state else "0",
                   CLUTCH_TITLE="off", CLAUDE_PLUGIN_ROOT=str(PLUGIN))
        return env

    @contextmanager
    def locked(self):
        self.prepare()
        with (self.directory / ".lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            self.validate()
            yield

    def payload(self, event, **fields):
        # Shared scripts only see canonical data, never nested untrusted responses.
        return dict(session_id=self.key, hook_event_name=event, **fields)


def shell_script(script, session=None, payload=None, args=(), capture=True, state=True):
    return subprocess.run(["sh", str(SCRIPTS / script), *args],
                          input=json.dumps(payload) if payload is not None else None,
                          text=True, capture_output=capture,
                          env=session.env(state=state) if session else clean_environment(),
                          timeout=8, check=False)


def host_context(session=None):
    cli = "python3 " + shlex.quote(str(SCRIPTS / "codex.py"))
    text = (
        "Clutch on Codex: use the clutch skills through their Codex wrappers. "
        "Resolve each helper's current CODEX_THREAD_ID afresh; never inherit a parent's session path. "
        "Record an uninvited line with `" + cli + " helper emit` before speaking. "
        "Run tests with `" + cli + " run -- <runner argv>` for repeat-red feedback; ordinary Bash output "
        "has no trustworthy exit status in Codex 0.174.0 hooks. "
        "Clutch does not arm background watches, beats or sweeps on Codex; run those skills explicitly. "
        "Hot actions are denied, not a one-keypress ask. Only the user can disable this specific hook "
        "in /hooks, authorize/retry an intended action and re-enable it. Never auto-disable or auto-allow."
    )
    if session:
        text += "\nClutch Codex state: " + str(session.directory) + "\nSession tag: " + session.tag
    return text


def adapt_constitution(text):
    return text.replace('append "emit model <epoch seconds>" to .clutch/session-state',
                        'run `python3 ' + shlex.quote(str(SCRIPTS / "codex.py")) + ' helper emit`')


def stateless_anchor(session, fields):
    # The shared anchor emits constitution/worklog/intent before its state gate.
    result = shell_script("anchor.sh", session, session.payload("SessionStart", **fields), state=False)
    if result.returncode == 0:
        print(adapt_constitution(result.stdout.rstrip()) + "\n\n" + host_context() +
              "\nPrivate session state is inactive or unavailable; shared context remains available.")


def hook(event):
    if event not in HOOKS:
        return 0
    raw = sys.stdin.buffer.read(1048577)
    if len(raw) > 1048576:
        return 0
    data = json.loads(raw)
    if not isinstance(data, dict) or data.get("hook_event_name") != event:
        return 0
    if event == "PreToolUse":
        inputs = data.get("tool_input")
        if data.get("tool_name") != "Bash" or not isinstance(inputs, dict):
            return 0
        command = inputs.get("command")
        if not isinstance(command, str) or not command or len(command) > 131072:
            return 0
        result = shell_script("hot-pause.sh", payload={"tool_name": "Bash", "tool_input": {"command": command}})
        if result.stdout:
            original = json.loads(result.stdout).get("hookSpecificOutput", {})
            if original.get("permissionDecision") == "ask":
                print(json.dumps({"hookSpecificOutput": {
                    "hookEventName": "PreToolUse", "permissionDecision": "deny",
                    "permissionDecisionReason": "Clutch hot action: " + original["permissionDecisionReason"] +
                    " Codex cannot offer the Claude ask flow. If you decide to proceed, manually disable this "
                    "Clutch hook in /hooks, authorize and retry the intended action, then re-enable it."
                }}))
        return 0
    # Identity is mandatory for every stateful hook. Never read peer fallback.
    session = Session(data.get("session_id", ""))
    cwd = data.get("cwd")
    if not isinstance(cwd, str) or Path(cwd).resolve() != Path.cwd().resolve():
        return 0
    fields = {}
    if event == "SessionStart":
        source = data.get("source")
        if source not in {"startup", "resume", "clear", "compact", "fork"}:
            return 0
        fields["source"] = "startup" if source == "fork" and not (session.directory / "session-state").exists() else source
        # Codex supplies no trustworthy parent-id/cold-fork input: do not seed peers.
    elif event == "UserPromptSubmit":
        if not isinstance(data.get("prompt"), str):
            return 0
        fields["prompt"] = data["prompt"]
    elif event == "Stop":
        fields["stop_hook_active"] = data.get("stop_hook_active") is True
        # No session_crons: do not trigger Claude's unavailable scheduling gates.
    if not session.active():
        if event == "SessionStart":
            stateless_anchor(session, fields)
        return 0
    try:
        with session.locked():
            result = shell_script(HOOKS[event], session, session.payload(event, **fields))
    except (Unavailable, OSError, subprocess.SubprocessError):
        if event == "SessionStart":
            stateless_anchor(session, fields)
        return 0
    if result.returncode:
        return 0
    if event == "SessionStart":
        context = adapt_constitution(result.stdout.rstrip())
        print(context + "\n\n" + host_context(session))
    elif result.stdout:
        output = json.loads(result.stdout)
        if event == "UserPromptSubmit":
            specific = output.get("hookSpecificOutput", {})
            specific.pop("sessionTitle", None)
            context = specific.get("additionalContext", "")
            # Do not leave a concrete parent's write path in a child's inherited prompt.
            context = context.replace("append 'emit model <epoch seconds>' to " +
                                      str(session.directory.relative_to(session.root)) + "/session-state",
                                      "run `python3 " + shlex.quote(str(SCRIPTS / "codex.py")) + " helper emit`")
            context = context.replace("then remove " + str(session.directory.relative_to(session.root)) + "/sprint-start",
                                      "then run `python3 " + shlex.quote(str(SCRIPTS / "codex.py")) + " helper sprint-stop`")
            specific["additionalContext"] = context + "\n" + host_context(session)
        print(json.dumps(output))
    return 0


def state_operation(session, operation, args):
    path = session.directory
    if operation == "identity":
        print(json.dumps({"host": "codex", "tag": session.tag, "state_dir": str(path), "root": str(session.root)}))
        return 0
    session.validate()
    if operation == "tempo" and not args:
        marker = path / "tempo"
        if not marker.is_file():
            return 1
        print(marker.read_text()[:32], end="")
        return 0
    if operation == "declined":
        if len(args) != 1:
            raise Unavailable("declined needs one rule")
        value = subprocess.check_output(["cksum"], input=(args[0] + "\n").encode()).decode().split()[0]
        marker = path / "session-state"
        return 0 if marker.is_file() and "declined " + value in marker.read_text().splitlines() else 1
    with session.locked():
        if operation == "tempo":
            if len(args) != 1 or args[0] not in GEARS:
                raise Unavailable("tempo needs one of: " + ", ".join(sorted(GEARS)))
            (path / "tempo").write_text(args[0] + "\n")
        elif operation == "sprint-start":
            if len(args) != 1 or not args[0].strip() or any(ord(c) < 32 for c in args[0]):
                raise Unavailable("sprint-start needs one single-line goal")
            (path / "sprint-start").write_text(str(int(time.time())) + " " + args[0] + "\n")
        elif operation == "sprint-stop":
            if args:
                raise Unavailable("sprint-stop takes no arguments")
            (path / "sprint-start").unlink(missing_ok=True)
        elif operation in {"emit", "decline"}:
            marker = path / "session-state"
            if operation == "emit":
                if args:
                    raise Unavailable("emit takes no arguments")
                count = sum(line.startswith("emit ") for line in marker.read_text().splitlines()) if marker.is_file() else 0
                if count >= 2:
                    return 1
                line = "emit model " + str(int(time.time()))
            else:
                if len(args) != 1:
                    raise Unavailable("decline needs one rule")
                value = subprocess.check_output(["cksum"], input=(args[0] + "\n").encode()).decode().split()[0]
                line = "declined " + value
            with marker.open("a") as stream:
                stream.write(line + "\n")
        else:
            raise Unavailable("unknown state operation")
    return 0


def helper(operation, args, session_id=None):
    session = Session(session_id)
    if operation in {"identity", "tempo", "sprint-start", "sprint-stop", "emit", "decline", "declined"}:
        return state_operation(session, operation, args)
    if operation == "status":
        if args:
            raise Unavailable("status takes no arguments")
        session.validate()
        return shell_script("status.sh", session, capture=False).returncode
    functions = {
        "worklog": "clutch_worklog_window", "open-loops": "clutch_open_loops",
        "owned-loops": "clutch_owned_loops", "ops-record": "clutch_ops_record",
        "ops-due": "clutch_ops_due", "beat-window": "clutch_beat_window",
    }
    if operation in functions:
        if operation in {"owned-loops", "ops-record", "beat-window"}:
            if not args:
                args = [session.tag]
            if not re.fullmatch(r"@[0-9a-f]{8}", args[0]):
                raise Unavailable("expected a Clutch @tag")
        allowed = {"worklog": [0], "open-loops": [0], "owned-loops": [1],
                   "ops-record": [1], "ops-due": [1], "beat-window": [1, 2]}
        if len(args) not in allowed[operation]:
            raise Unavailable("invalid helper arguments")
        if operation == "ops-due" and args[0] not in {"brief", "window"}:
            raise Unavailable("ops-due accepts brief or window")
        if operation == "beat-window" and len(args) == 2 and args[1] != "peek":
            raise Unavailable("beat-window accepts only peek")
        command = '. "$1" || exit 2; shift; ' + functions[operation] + ' "$@"'
        return subprocess.run(["sh", "-c", command, "clutch-helper", str(SCRIPTS / "prelude.sh"), *args],
                              env=session.env(), check=False).returncode
    if operation in {"ops-enter", "ops-leave"}:
        if args:
            raise Unavailable(operation + " takes no arguments")
        brain = Path.home() / ".clutch"
        watch = brain / "watch"
        record = watch / (session.tag[1:] + ".beat")
        for entry in (brain, watch, record):
            if entry.is_symlink():
                raise Unavailable("unsafe ops record")
        if operation == "ops-leave":
            record.unlink(missing_ok=True)
        elif os.environ.get("CLUTCH_BEAT") != "off" and brain.is_dir():
            watch.mkdir(exist_ok=True)
            try:
                with record.open("x") as stream:
                    stream.write("last " + str(int(time.time())) + "\n")
            except FileExistsError:
                pass
        return 0
    scripts = {"merge": "merge.sh", "tablet-inbox": "tablet-inbox.sh", "opsview-sync": "opsview-sync.sh"}
    if operation in scripts:
        if operation == "merge":
            if not args:
                args = [session.tag]
            if len(args) != 1 or (args[0] != "--unwatched" and not re.fullmatch(r"@[0-9a-f]{8}", args[0])):
                raise Unavailable("merge needs one @tag or --unwatched")
        return subprocess.run(["sh", str(SCRIPTS / scripts[operation]), *args],
                              env=session.env(), check=False).returncode
    raise Unavailable("unknown helper operation: " + operation)


def runner(argv, session_id=None):
    if argv and argv[0] == "--":
        argv = argv[1:]
    if not argv:
        raise Unavailable("run needs executable argv after --")
    try:
        session = Session(session_id)
        session.validate()
    except (Unavailable, OSError, subprocess.SubprocessError) as error:
        session = None
        print("Clutch feedback unavailable: " + str(error), file=sys.stderr)
    interrupted = []
    process = None

    def signal_group(signum):
        # start_new_session makes the child's PID its own process-group ID.
        # Never signal the wrapper's inherited group or the caller's group.
        try:
            os.killpg(process.pid, signum)
        except ProcessLookupError:
            return False
        except PermissionError:
            # macOS denies signals to zombie-only groups; prove no live member remains.
            listing = subprocess.run(["ps", "-axo", "pgid=,stat="], check=True,
                                     capture_output=True, text=True, timeout=1)
            states = [state for group, state in
                      (line.split() for line in listing.stdout.splitlines())
                      if int(group) == process.pid]
            if any(not state.startswith("Z") for state in states):
                raise
            return False
        return True

    def forward(signum, _frame):
        interrupted.append(signum)
        if process is not None:
            signal_group(signum)

    previous = {sig: signal.signal(sig, forward) for sig in (signal.SIGINT, signal.SIGTERM)}
    try:
        if interrupted:
            return 128 + interrupted[0]
        try:
            process = subprocess.Popen(argv, shell=False, start_new_session=True)
        except FileNotFoundError as error:
            print(str(error), file=sys.stderr)
            return 127
        except OSError as error:
            print(str(error), file=sys.stderr)
            return 126
        if interrupted:
            signal_group(interrupted[0])
        while not interrupted:
            try:
                code = process.wait(timeout=0.1)
                break
            except subprocess.TimeoutExpired:
                continue
        if interrupted:
            # Give the owned group a bounded opportunity to clean up, even if
            # the direct shell exits first. Then stop remaining group members.
            deadline = time.monotonic() + 1
            while time.monotonic() < deadline:
                if not signal_group(0):
                    break
                time.sleep(0.02)
            return 128 + interrupted[0]
    finally:
        try:
            if process is not None:
                signal_group(signal.SIGKILL)
                process.wait()
        finally:
            for sig, handler in previous.items():
                signal.signal(sig, handler)
    if interrupted:
        return 128 + interrupted[0]
    if code < 0:
        return 128 - code
    # Shells commonly normalize a signal as 128+signal. These positive codes
    # are ambiguous, so neither count nor clear a test-failure record.
    if code >= 128:
        return code
    if session and session.git:
        try:
            event = "PostToolUse" if code == 0 else "PostToolUseFailure"
            with session.locked():
                result = shell_script("red-moment.sh", session, session.payload(
                    event, tool_name="Bash", tool_input={"command": shlex.join(argv)}))
            if result.stdout and result.returncode == 0:
                context = json.loads(result.stdout).get("hookSpecificOutput", {}).get("additionalContext")
                if isinstance(context, str) and context:
                    print("\nClutch runner context: " + context[:4096], file=sys.stderr)
        except (Unavailable, OSError, ValueError, subprocess.SubprocessError) as error:
            print("Clutch feedback unavailable: " + str(error), file=sys.stderr)
    return code


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    p = commands.add_parser("hook")
    p.add_argument("event")
    for name in ("helper", "run", "skill"):
        p = commands.add_parser(name)
        if name != "skill":
            p.add_argument("--session-id")
        if name == "helper":
            p.add_argument("operation")
        if name == "skill":
            p.add_argument("name")
        else:
            p.add_argument("arguments", nargs=argparse.REMAINDER)
    p = commands.add_parser("generate")
    p.add_argument("--check", action="store_true")
    args = parser.parse_args()
    try:
        if args.command == "hook":
            return hook(args.event)
        if args.command == "helper":
            return helper(args.operation, args.arguments, args.session_id)
        if args.command == "run":
            return runner(args.arguments, args.session_id)
        from codex_skills import generate, render
        if args.command == "generate":
            return generate(args.check)
        print(render(args.name))
        return 0
    except (Unavailable, OSError, ValueError, subprocess.SubprocessError) as error:
        if args.command == "hook":
            return 0
        print("Clutch: " + str(error), file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
