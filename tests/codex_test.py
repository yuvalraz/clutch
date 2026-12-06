"""Native host boundary tests: real subprocesses, isolated homes and git state."""
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import signal
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
ADAPTER = ROOT / "scripts/codex.py"
SID = "019b0000-aaaa-4000-8000-000000000001"
PEER = "019b0000-aaaa-4000-8000-000000000002"


class CodexTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.repo = self.base / "repo with spaces"
        self.repo.mkdir()
        self.home = self.base / "home"
        self.home.mkdir()
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.env = dict(os.environ, HOME=str(self.home), CODEX_THREAD_ID=SID,
                        PATH=str(self.bin) + os.pathsep + os.environ["PATH"],
                        PYTHONDONTWRITEBYTECODE="1")
        for key in list(self.env):
            if key.startswith("CLUTCH_") or key.startswith("GIT_"):
                self.env.pop(key)
        for args in (("init", "-q"), ("config", "user.email", "test@example.invalid"),
                     ("config", "user.name", "Test")):
            self.git(*args)
        (self.repo / "tracked").write_text("one\n")
        self.git("add", "tracked")
        self.git("commit", "-qm", "fixture")
        runner = self.bin / "pytest"
        runner.write_text("#!/bin/sh\nprintf '%s' \"${RUN_STDOUT:-}\"\nprintf '%s' \"${RUN_STDERR:-}\" >&2\nif [ \"${RUN_SIGNAL:-}\" = yes ]; then kill -TERM $$; fi\nif [ -n \"${RUN_SLEEP:-}\" ]; then sleep \"$RUN_SLEEP\"; fi\nexit \"${RUN_EXIT:-1}\"\n")
        runner.chmod(0o755)

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, env=self.env,
                              capture_output=True, text=True, check=True)

    def call(self, *args, input=None, env=None, cwd=None):
        return subprocess.run([sys.executable, str(ADAPTER), *args],
                              input=input, capture_output=True, text=True,
                              cwd=cwd or self.repo, env=env or self.env, timeout=20)

    def hook(self, event, sid=SID, **kwargs):
        payload = dict(session_id=sid, cwd=str(self.repo), hook_event_name=event,
                       transcript_path=None, **kwargs)
        return self.call("hook", event, input=json.dumps(payload))

    def state(self, sid=SID):
        digest = hashlib.sha256(("codex:" + sid).encode()).hexdigest()
        return self.repo / ".clutch" / "codex" / digest

    def runner(self, **env):
        return self.call("run", "--", "pytest", env=dict(self.env, **env))

    def test_native_packaging_selects_four_hooks(self):
        manifest = json.loads((ROOT / ".codex-plugin/plugin.json").read_text())
        hooks = json.loads((ROOT / manifest["hooks"]).read_text())["hooks"]
        self.assertEqual(set(hooks), {"SessionStart", "PreToolUse", "UserPromptSubmit", "Stop"})
        self.assertEqual(len(list((ROOT / manifest["skills"]).glob("*/SKILL.md"))), 23)
        self.assertEqual(manifest["version"], json.loads((ROOT / ".claude-plugin/plugin.json").read_text())["version"])

    def test_hot_actions_use_supported_deny_not_ask(self):
        for command in ("git push --force", "git reset --hard", "git branch -D old", "git clean -fd"):
            with self.subTest(command=command):
                result = self.hook("PreToolUse", tool_name="Bash", tool_input={"command": command})
                self.assertEqual(result.returncode, 0, result.stderr)
                output = json.loads(result.stdout)["hookSpecificOutput"]
                self.assertEqual(output["permissionDecision"], "deny")
                self.assertEqual(output["hookEventName"], "PreToolUse")
                self.assertNotIn("updatedInput", output)
        self.assertEqual(self.hook("PreToolUse", tool_name="Bash", tool_input={"command": "git status"}).stdout, "")
        self.assertEqual(self.hook("PreToolUse", tool_name="apply_patch", tool_input={"command": "git reset --hard"}).stdout, "")

    def test_nested_payload_cannot_spoof_hot_action(self):
        result = self.hook("PreToolUse", tool_name="Bash", tool_input={"command": "git status"},
                           noise={"tool_name": "Bash", "command": "git reset --hard"})
        self.assertEqual(result.stdout, "")

    def test_same_prefix_sessions_and_claude_are_isolated(self):
        legacy = self.repo / ".clutch/s" / SID[:8]
        legacy.mkdir(parents=True)
        (legacy / "session-state").write_text("emit legacy\n")
        (legacy / "tempo").write_text("ferment\n")
        old = time.time() - 10 * 86400
        for path in (legacy / "session-state", legacy / "tempo", legacy):
            os.utime(path, (old, old))
        self.hook("SessionStart", source="startup")
        self.call("helper", "tempo", "craft")
        self.hook("SessionStart", sid=PEER, source="fork")
        self.assertTrue(self.state().is_dir())
        self.assertTrue(self.state(PEER).is_dir())
        self.assertNotEqual(self.state(), self.state(PEER))
        self.assertFalse((self.state(PEER) / "tempo").exists())
        self.assertEqual((legacy / "session-state").read_text(), "emit legacy\n")
        self.assertEqual((legacy / "tempo").read_text(), "ferment\n")
        own = json.loads(self.call("helper", "identity").stdout)
        peer = json.loads(self.call("helper", "identity", env=dict(self.env, CODEX_THREAD_ID=PEER)).stdout)
        self.assertNotEqual(own["tag"], peer["tag"])
        self.assertNotEqual(own["tag"], "@" + SID[:8])

    def test_compact_preserves_budget_and_tempo(self):
        self.hook("SessionStart", source="startup")
        self.call("helper", "tempo", "craft")
        self.call("helper", "emit")
        before = (self.state() / "session-state").read_bytes()
        self.hook("SessionStart", source="compact")
        self.assertEqual((self.state() / "session-state").read_bytes(), before)
        self.assertEqual((self.state() / "tempo").read_text(), "craft\n")

    def test_prompt_and_status_read_rendered_skill_writes_without_hook_env(self):
        self.hook("SessionStart", source="startup")
        rendered = self.call("skill", "intent")
        self.assertEqual(rendered.returncode, 0, rendered.stderr)
        commands = re.findall(r"(?m)^\s*(python3 .* helper tempo craft)\s*$", rendered.stdout)
        self.assertEqual(len(commands), 1)
        subprocess.run(commands[0], shell=True, cwd=self.repo, env=self.env, check=True,
                       capture_output=True)
        self.call("helper", "sprint-start", "one check")
        self.call("helper", "emit")
        prompt = self.hook("UserPromptSubmit", prompt="continue")
        data = json.loads(prompt.stdout)["hookSpecificOutput"]
        self.assertIn("tempo gear: craft", data["additionalContext"])
        self.assertIn("clutch-budget: 1/2", data["additionalContext"])
        self.assertNotIn("sessionTitle", data)
        status_skill = self.call("skill", "status")
        commands = re.findall(r"(?m)^\s*(python3 .* helper status)\s*$", status_skill.stdout)
        self.assertEqual(len(commands), 1)
        status = subprocess.run(commands[0], shell=True, cwd=self.repo, env=self.env,
                                capture_output=True, text=True, check=True)
        self.assertIn("1 of 2", status.stdout)
        self.assertIn("one check", status.stdout)
        child = self.call("helper", "status", env=dict(self.env, CODEX_THREAD_ID=PEER,
                          CLUTCH_CODEX_STATE_DIR=str(self.state())))
        self.assertNotIn("one check", child.stdout)
        self.assertNotIn("1 of 2", child.stdout)
        self.assertFalse(self.state(PEER).exists())

    def test_missing_identity_and_symlinks_never_fall_back(self):
        legacy = self.repo / ".clutch"
        legacy.mkdir()
        (legacy / "session-state").write_text("emit sentinel\n")
        env = dict(self.env)
        env.pop("CODEX_THREAD_ID")
        result = self.call("helper", "status", env=env)
        self.assertNotEqual(result.returncode, 0)
        self.hook("SessionStart", sid="../../other", source="startup")
        target = self.base / "elsewhere"
        target.mkdir()
        (legacy / "codex").symlink_to(target, target_is_directory=True)
        self.hook("SessionStart", source="startup")
        self.assertEqual(list(target.iterdir()), [])
        self.assertEqual((legacy / "session-state").read_text(), "emit sentinel\n")

    def test_stateless_startup_and_shared_helpers_survive_excluded_or_unsafe_state(self):
        brain = self.home / ".clutch"
        brain.mkdir()
        (brain / "worklog.md").write_text(f"{int(time.time())} fixture on: SHARED_CONTEXT_SENTINEL\n")
        plain = self.base / "inactive plain"
        plain.mkdir()
        unsafe = self.base / "unsafe plain"
        unsafe.mkdir()
        target = self.base / "state target"
        target.mkdir()
        (target / "session-state").write_text("emit peer sentinel\n")
        (unsafe / ".clutch").symlink_to(target, target_is_directory=True)
        cases = [(self.home, self.env), (plain, self.env),
                 (plain, dict(self.env, CLUTCH_PLAIN="off")), (unsafe, self.env)]
        for cwd, env in cases:
            with self.subTest(cwd=cwd.name, plain=env.get("CLUTCH_PLAIN")):
                payload = dict(hook_event_name="SessionStart", session_id=SID,
                               source="startup", cwd=str(cwd), transcript_path=None)
                output = self.call("hook", "SessionStart", input=json.dumps(payload), cwd=cwd, env=env)
                self.assertEqual(output.returncode, 0, output.stderr)
                self.assertIn("# Clutch constitution", output.stdout)
                self.assertIn("SHARED_CONTEXT_SENTINEL", output.stdout)
                self.assertIn("Intent for this session:", output.stdout)
                shared = self.call("helper", "worklog", cwd=cwd, env=env)
                self.assertEqual(shared.returncode, 0, shared.stderr)
                self.assertIn("SHARED_CONTEXT_SENTINEL", shared.stdout)
                if cwd != plain or env.get("CLUTCH_PLAIN") == "off":
                    self.assertNotEqual(self.call("helper", "tempo", "craft", cwd=cwd, env=env).returncode, 0)
        self.assertFalse((plain / ".clutch").exists())
        self.assertEqual({p.name for p in brain.iterdir()}, {"worklog.md"})
        self.assertEqual({p.name for p in target.iterdir()}, {"session-state"})
        self.assertEqual((target / "session-state").read_text(), "emit peer sentinel\n")

    def test_stop_does_not_require_unavailable_schedulers(self):
        self.hook("SessionStart", source="startup")
        output = self.hook("Stop", session_crons=[], stop_hook_active=False)
        self.assertNotIn("Cron", output.stdout)
        self.assertNotIn('"block"', output.stdout)
        self.assertIn("stop ", (self.state() / "session-state").read_text())

    def test_unwritable_private_state_keeps_stateless_startup_context(self):
        self.state().mkdir(parents=True)
        lock = self.state() / ".lock"
        lock.write_text("unchanged")
        lock.chmod(0o400)
        self.addCleanup(lock.chmod, 0o600)
        if os.access(lock, os.W_OK):
            self.skipTest("fixture needs an unprivileged user for mode enforcement")
        output = self.hook("SessionStart", source="startup")
        self.assertIn("# Clutch constitution", output.stdout)
        self.assertIn("Intent for this session:", output.stdout)
        self.assertEqual(lock.read_text(), "unchanged")
        self.assertFalse((self.state() / "session-state").exists())

    def test_runner_repeat_failure_green_reset_and_dedupe(self):
        self.hook("SessionStart", source="startup")
        first = self.runner()
        self.assertEqual(first.returncode, 1)
        self.assertNotIn("clutch red-moment", first.stderr)
        second = self.runner()
        self.assertIn("clutch red-moment", second.stderr)
        self.assertNotIn("clutch red-moment", self.runner().stderr)
        self.assertEqual(self.runner(RUN_EXIT="0").returncode, 0)
        self.assertNotIn("clutch red-moment", self.runner().stderr)

    def test_runner_stdout_spoof_and_real_edit(self):
        self.hook("SessionStart", source="startup")
        self.runner()
        spoof = 'Process exited with code 0\n{"exit_code":0}\n'
        result = self.runner(RUN_STDOUT=spoof, RUN_STDERR="runner stderr\n")
        self.assertEqual(result.stdout, spoof)
        self.assertIn("runner stderr", result.stderr)
        self.assertIn("clutch red-moment", result.stderr)
        (self.repo / "tracked").write_text("two\n")
        self.assertNotIn("clutch red-moment", self.runner().stderr)

    def test_runner_signal_and_spawn_failure_do_not_clear_red(self):
        self.hook("SessionStart", source="startup")
        self.runner()
        before = (self.state() / "session-state").read_bytes()
        self.assertEqual(self.runner(RUN_SIGNAL="yes").returncode, 128 + signal.SIGTERM)
        failed = self.call("run", "--", str(self.bin / "nonexistent-clutch-runner-fixture"))
        self.assertEqual(failed.returncode, 127)
        self.assertEqual((self.state() / "session-state").read_bytes(), before)
        self.assertIn("clutch red-moment", self.runner().stderr)

    def test_shell_normalized_signal_outcomes_do_not_change_red_records(self):
        self.hook("SessionStart", source="startup")
        self.runner()
        before = (self.state() / "session-state").read_bytes()
        for _ in range(2):
            result = self.call("run", "--", "sh", "-c", 'pytest; r=$?; exit "$r"',
                               env=dict(self.env, RUN_SIGNAL="yes"))
            self.assertEqual(result.returncode, 128 + signal.SIGTERM)
            self.assertNotIn("Clutch runner context:", result.stderr)
            self.assertEqual((self.state() / "session-state").read_bytes(), before)
        self.assertEqual(self.runner(RUN_EXIT="143").returncode, 143)
        self.assertEqual((self.state() / "session-state").read_bytes(), before)

    def test_cancellation_stops_owned_descendants_but_not_unrelated_processes(self):
        self.hook("SessionStart", source="startup")
        self.runner()
        before = (self.state() / "session-state").read_bytes()
        unrelated = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(20)"],
                                     env=self.env, cwd=self.repo)
        try:
            for ignore_term in (False, True):
                with self.subTest(ignore_term=ignore_term):
                    marker = self.base / ("survived-" + str(ignore_term))
                    child = self.base / "child.py"
                    child.write_text("import pathlib,signal,time\n" +
                                     ("signal.signal(signal.SIGTERM,signal.SIG_IGN)\n" if ignore_term else "") +
                                     "print('ready',flush=True)\ntime.sleep(2)\n" +
                                     "pathlib.Path(" + repr(str(marker)) + ").write_text('survived')\n")
                    command = shlex.join([sys.executable, str(child)]) + "; exit 1"
                    process = subprocess.Popen([sys.executable, str(ADAPTER), "run", "--", "sh", "-c", command],
                                               cwd=self.repo, env=self.env, stdout=subprocess.PIPE,
                                               stderr=subprocess.PIPE, text=True)
                    try:
                        self.assertEqual(process.stdout.readline(), "ready\n")
                        process.terminate()
                        _stdout, stderr = process.communicate(timeout=5)
                        self.assertEqual(process.returncode, 128 + signal.SIGTERM)
                        self.assertNotIn("Clutch runner context:", stderr)
                        self.assertFalse(marker.exists(), "canceled descendant kept running")
                        self.assertIsNone(unrelated.poll(), "cancellation reached an unrelated process")
                        self.assertEqual((self.state() / "session-state").read_bytes(), before)
                    finally:
                        if process.poll() is None:
                            process.kill()
                            process.communicate(timeout=5)
        finally:
            unrelated.terminate()
            unrelated.wait(timeout=5)

    def test_completed_command_stops_owned_descendants(self):
        prefix = [sys.executable, str(ADAPTER), "run", "--"]
        heavy = os.environ.get("CLUTCH_TEST_HEAVY_CHECK")
        if heavy:
            prefix = [sys.executable, heavy, "--timeout", "10", "--"] + prefix
        unrelated = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(90)"],
                                     cwd=self.repo, env=self.env)
        try:
            for code in (0, 7, 128 + signal.SIGTERM):
                with self.subTest(exit_code=code, heavy=bool(heavy)):
                    heartbeat = self.base / ("heartbeat-" + str(code))
                    pidfile = self.base / ("owned-pid-" + str(code))
                    child = ("import pathlib,signal,time\n"
                             "signal.signal(signal.SIGTERM,signal.SIG_IGN)\n"
                             "while True:\n"
                             "    with pathlib.Path(" + repr(str(heartbeat)) + ").open('a') as f: f.write('beat\\n')\n"
                             "    time.sleep(0.03)\n")
                    program = ("import os,pathlib,signal,subprocess,sys,time\n"
                               "p=subprocess.Popen([sys.executable,'-c'," + repr(child) + "],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)\n"
                               "pathlib.Path(" + repr(str(pidfile)) + ").write_text(str(p.pid))\n"
                               "deadline=time.monotonic()+5\n"
                               "while not pathlib.Path(" + repr(str(heartbeat)) + ").exists():\n"
                               "    assert time.monotonic()<deadline, 'child never became ready'\n"
                               "    time.sleep(0.01)\n" +
                               ("os.kill(os.getpid(),signal.SIGTERM)\n" if code >= 128 else
                                "sys.exit(" + str(code) + ")\n"))
                    try:
                        result = subprocess.run(prefix + [sys.executable, "-c", program],
                                                cwd=self.repo, env=dict(self.env, CC10X_HEAVY_DIR=str(self.base / "locks")),
                                                capture_output=True, text=True, timeout=15)
                        pid = int(pidfile.read_text())
                        self.assertEqual(result.returncode, code, result.stderr)
                        before = heartbeat.read_text()
                        self.assertTrue(before, "owned child never ran")
                        time.sleep(0.15)
                        self.assertEqual(heartbeat.read_text(), before, "owned descendant kept running after command exit")
                        state = subprocess.run(["ps", "-p", str(pid), "-o", "stat="],
                                               capture_output=True, text=True, timeout=2)
                        self.assertIn(state.returncode, (0, 1), state.stderr)
                        self.assertEqual(state.stderr, "")
                        self.assertTrue(not state.stdout.strip() or state.stdout.strip().startswith("Z"),
                                        "owned descendant is still live: " + state.stdout)
                        self.assertIsNone(unrelated.poll(), "cleanup reached an unrelated process")
                    finally:
                        if pidfile.exists():
                            try:
                                os.kill(int(pidfile.read_text()), signal.SIGKILL)
                            except (ProcessLookupError, PermissionError):
                                pass
        finally:
            unrelated.terminate()
            unrelated.wait(timeout=5)

    def test_cancellation_waits_for_delayed_child_cleanup(self):
        pidfile = self.base / "owned-child-pid"
        program = ("import os,pathlib,signal,sys,time\n"
                   "def stop(*_):\n    time.sleep(0.3)\n    sys.exit(0)\n"
                   "signal.signal(signal.SIGTERM,stop)\n"
                   "pathlib.Path(" + repr(str(pidfile)) + ").write_text(str(os.getpid()))\n"
                   "print('ready',flush=True)\ntime.sleep(30)\n")
        # Only Darwin produces EPERM for this real zombie fixture.
        tables = ("actual", "live", "unavailable", "malformed") if sys.platform == "darwin" else ("actual",)
        for table in tables:
            with self.subTest(process_table=table):
                if table != "actual":
                    ps = self.bin / "ps"
                    if table == "unavailable":
                        response = "raise SystemExit(1)\n"
                    elif table == "malformed":
                        response = "print('not a process table')\n"
                    else:
                        response = "print(Path(" + repr(str(pidfile)) + ").read_text() + ' S')\n"
                    ps.write_text("#!" + sys.executable + "\nfrom pathlib import Path\n" +
                                  response)
                    ps.chmod(0o755)
                process = subprocess.Popen([sys.executable, str(ADAPTER), "run", "--",
                                            sys.executable, "-c", program],
                                           cwd=self.repo, env=self.env, stdout=subprocess.PIPE,
                                           stderr=subprocess.PIPE, text=True)
                try:
                    self.assertEqual(process.stdout.readline(), "ready\n")
                    process.terminate()
                    _stdout, stderr = process.communicate(timeout=5)
                    expected = 128 + signal.SIGTERM if table == "actual" else 2
                    self.assertEqual(process.returncode, expected, stderr)
                    if table == "actual":
                        self.assertEqual(stderr, "")
                    else:
                        self.assertIn("Clutch:", stderr)
                finally:
                    if process.poll() is None:
                        process.kill()
                        process.communicate(timeout=5)

    def test_runner_is_argv_preserving_and_current_session(self):
        program = "import os,sys; print(os.getcwd()); print(os.environ['CODEX_THREAD_ID']); print(repr(sys.argv[1:])); print('err',file=sys.stderr)"
        result = self.call("run", "--", sys.executable, "-c", program, "a b", "$(touch bad)", "; echo no")
        self.assertEqual(result.returncode, 0)
        self.assertIn(str(self.repo), result.stdout)
        self.assertIn(SID, result.stdout)
        self.assertIn("$(touch bad)", result.stdout)
        self.assertEqual(result.stderr, "err\n")
        self.assertFalse((self.repo / "bad").exists())

    def test_pending_runner_and_parent_cancellation_do_not_update_records(self):
        executable = self.bin / "pytest"
        executable.write_text("#!" + sys.executable + "\nimport os,time\nprint('ready',flush=True)\ntime.sleep(int(os.getenv('CANCEL_SLEEP','0')))\nraise SystemExit(1)\n")
        executable.chmod(0o755)
        self.call("run", "--", "pytest")
        before = (self.state() / "session-state").read_bytes()
        process = subprocess.Popen([sys.executable, str(ADAPTER), "run", "--", "pytest"],
                                   cwd=self.repo, env=dict(self.env, CANCEL_SLEEP="30"),
                                   stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        try:
            self.assertEqual(process.stdout.readline(), "ready\n")
            self.assertEqual((self.state() / "session-state").read_bytes(), before)
            process.terminate()
            _stdout, stderr = process.communicate(timeout=5)
            self.assertEqual(process.returncode, 128 + signal.SIGTERM)
            self.assertNotIn("clutch red-moment", stderr)
            self.assertEqual((self.state() / "session-state").read_bytes(), before)
        finally:
            if process.poll() is None:
                process.kill()
                process.communicate()

    def test_runner_expected_failures_and_spent_cap_stay_quiet(self):
        self.hook("SessionStart", source="startup")
        for _ in range(2):
            output = self.call("run", "--", "pytest", "--expect-fail")
            self.assertEqual(output.returncode, 1)
            self.assertNotIn("clutch red-moment", output.stderr)
        self.assertNotIn("redmoment ", (self.state() / "session-state").read_text())
        self.call("helper", "emit")
        self.call("helper", "emit")
        self.assertNotEqual(self.call("helper", "emit").returncode, 0)
        self.runner()
        self.assertNotIn("clutch red-moment", self.runner().stderr)

    def test_plain_folder_activation_nested_cwd_and_explicit_identity(self):
        plain = self.base / "plain"
        plain.mkdir()
        self.assertEqual(self.call("helper", "tempo", "craft", cwd=plain).returncode, 0)
        payload = dict(session_id=SID, cwd=str(plain), hook_event_name="UserPromptSubmit", prompt="go")
        result = self.call("hook", "UserPromptSubmit", input=json.dumps(payload), cwd=plain)
        self.assertIn("tempo gear: craft", result.stdout)
        self.call("helper", "sprint-start", "plain goal", cwd=plain)
        status = self.call("helper", "status", cwd=plain)
        self.assertIn("Codex session state:", status.stdout)
        self.assertIn("plain goal", status.stdout)
        nested = self.repo / "nested"
        nested.mkdir()
        explicit = self.call("helper", "--session-id", PEER, "identity", cwd=nested)
        identity = json.loads(explicit.stdout)
        self.assertEqual(identity["root"], str(self.repo.resolve()))
        self.assertEqual(identity["state_dir"], str(self.state(PEER).resolve()))

    def test_stateless_render_rejects_identity_override(self):
        result = self.call("skill", "--session-id", PEER, "intent")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("unrecognized arguments", result.stderr)

    def test_worktree_status_is_read_only_and_uses_current_worktree(self):
        worktree = self.base / "linked worktree"
        self.git("worktree", "add", "-qb", "fixture-linked", str(worktree))
        result = self.call("helper", "status", cwd=worktree)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("no state for this Codex session yet", result.stdout)
        self.assertFalse((worktree / ".clutch").exists())
        self.call("helper", "sprint-start", "linked goal", cwd=worktree)
        result = self.call("helper", "status", cwd=worktree)
        self.assertIn("linked goal", result.stdout)
        self.assertFalse((self.repo / ".clutch").exists())

    def test_codex_isolation_does_not_depend_on_claude_feature_flags(self):
        env = dict(self.env, CLUTCH_WATCH="off", CLUTCH_PER_SESSION="off")
        self.assertEqual(self.call("helper", "tempo", "craft", env=env).returncode, 0)
        self.assertEqual((self.state() / "tempo").read_text(), "craft\n")
        self.assertFalse((self.repo / ".clutch/tempo").exists())
        sentinel = self.base / "outside"
        sentinel.write_text("unchanged")
        (self.state() / "sprint-start").symlink_to(sentinel)
        result = self.call("helper", "sprint-start", "new goal")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(sentinel.read_text(), "unchanged")

    def test_shared_worklog_ownership_uses_full_host_identity(self):
        brain = self.home / ".clutch"
        brain.mkdir()
        own = json.loads(self.call("helper", "identity").stdout)["tag"]
        peer_env = dict(self.env, CODEX_THREAD_ID=PEER)
        peer = json.loads(self.call("helper", "identity", env=peer_env).stdout)["tag"]
        now = int(time.time())
        (brain / "worklog.md").write_text(
            f"{now} fixture wait: gh:owner/repo#1 base {own} mine\n"
            f"{now} fixture wait: gh:owner/repo#2 base {peer} peer\n"
            f"{now} fixture wait: gh:owner/repo#3 base @{SID[:8]} claude\n")
        mine = self.call("helper", "owned-loops")
        other = self.call("helper", "owned-loops", env=peer_env)
        self.assertEqual(mine.returncode, 0, mine.stderr)
        self.assertIn("mine", mine.stdout)
        self.assertNotIn("peer", mine.stdout)
        self.assertNotIn("claude", mine.stdout)
        self.assertIn("peer", other.stdout)
        self.assertNotIn("mine", other.stdout)

    def test_malformed_hook_is_quiet_and_native_posttooluse_not_consumed(self):
        for payload in ("not JSON", "[]", "null", '{"session_id":true}'):
            result = self.call("hook", "SessionStart", input=payload)
            self.assertEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")
        result = self.hook("PostToolUse", tool_name="Bash", tool_input={"command": "pytest"},
                           tool_response="Process exited with code 0")
        self.assertEqual(result.stdout, "")
        self.assertFalse((self.repo / ".clutch").exists())

    def test_review_feedback_keeps_workflow_ownership_in_both_hosts(self):
        for name in ("intent", "review", "watch", "beat"):
            with self.subTest(skill=name):
                rendered = self.call("skill", name)
                self.assertEqual(rendered.returncode, 0, rendered.stderr)
                source = (ROOT / "skills" / name / "SKILL.md").read_text()
                for text in (source, rendered.stdout):
                    text = " ".join(text.split())
                    self.assertIn("When cc10x governs, its budget and final-revision proof apply", text)
                    self.assertIn("including fix-in-place feedback", text)
                    self.assertIn("Check external findings against current code and batch verified defects", text)
                    if name in ("intent", "review"):
                        self.assertIn("Clutch adds no separate cap or exception", text)
                        self.assertIn("Without a governing workflow", text)
                        self.assertIn("Reserve the final run for the final revision", text)
                        self.assertIn("substantive unreviewed changes cannot be called reviewed", text)
                        self.assertIn("Required unresolved defects keep the PR blocked", text)
                        self.assertIn("fix-in-place does not bypass the budget", text)
                        self.assertNotIn("outside the round and the cap", text)
                    else:
                        self.assertIn("do not start a separate Clutch remediation loop", text)
                        self.assertIn("standalone review limits", text)

    def test_heavy_admission_wraps_repeat_red_runner(self):
        rendered = self.call("skill", "status")
        self.assertEqual(rendered.returncode, 0, rendered.stderr)
        for text in (rendered.stdout, (ROOT / "docs/codex.md").read_text()):
            text = " ".join(text.split())
            self.assertIn("heavy_check → Clutch run → test command", text)
            self.assertIn("admission and configuration failures stay outside repeat-red feedback", text)
            self.assertIn("agent-common/SKILL.md#test-process-discipline", text)
            self.assertIn("Standalone Clutch keeps the direct runner above", text)

    def test_all_skills_render_and_generated_wrappers_are_current(self):
        result = self.call("generate", "--check")
        self.assertEqual(result.returncode, 0, result.stderr)
        for source in sorted((ROOT / "skills").glob("*/SKILL.md")):
            with self.subTest(skill=source.parent.name):
                result = self.call("skill", source.parent.name)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("${CLAUDE_PLUGIN_ROOT}", result.stdout)
                self.assertNotIn('T=\'@<tag>\'; F="$ROOT/.clutch', result.stdout)


    def test_source_drift_is_rejected_before_wrapper_generation(self):
        plugin = self.base / "plugin copy"
        for directory in ("scripts", "codex", "skills/intent"):
            (plugin / directory).mkdir(parents=True)
        for name in ("scripts/codex.py", "scripts/codex_skills.py", "codex/adaptations.json",
                     "codex/host-adapter.md", "skills/intent/SKILL.md"):
            shutil.copy2(ROOT / name, plugin / name)
        source = plugin / "skills/intent/SKILL.md"
        source.write_text(source.read_text() + "\nNew unreviewed source procedure.\n")
        for args in (("skill", "intent"), ("generate",)):
            result = subprocess.run([sys.executable, str(plugin / "scripts/codex.py"), *args],
                                    cwd=self.repo, env=self.env, capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("shared source changed", result.stderr)
        self.assertFalse((plugin / "codex/skills").exists())


if __name__ == "__main__":
    unittest.main()
