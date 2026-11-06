"""Login preflight races, using the managed controller without desktop actions."""

import contextlib
import importlib.util
import io
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch

SOURCE = Path(__file__).resolve().parents[1] / "home/dot_config/hypr/startup.py"
SPEC = importlib.util.spec_from_file_location("hypr_startup_readiness", SOURCE)
assert SPEC is not None and SPEC.loader is not None
startup = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(startup)


class StartupReadinessTests(unittest.TestCase):
    def setUp(self):
        self.current = object()
        self.session = SimpleNamespace(desktop=MagicMock(return_value=self.current))
        self.stack = contextlib.ExitStack()
        self.addCleanup(self.stack.close)
        self.stack.enter_context(
            patch.object(startup, "load_session", return_value=self.session)
        )
        self.lock = self.stack.enter_context(patch.object(startup, "startup_lock"))
        self.start = self.stack.enter_context(
            patch.object(startup, "start", return_value=0)
        )
        self.sleep = self.stack.enter_context(patch("time.sleep"))
        self.clock = self.stack.enter_context(patch("time.monotonic", return_value=0))
        self.error = self.stack.enter_context(contextlib.redirect_stderr(io.StringIO()))
        self.stack.enter_context(contextlib.redirect_stdout(io.StringIO()))

    def test_login_waits_for_verified_desktop_before_any_mutation(self):
        calls = 0

        def desktop(env):
            nonlocal calls
            self.assertIsInstance(env, dict)
            self.lock.assert_not_called()
            self.start.assert_not_called()
            calls += 1
            if calls == 1:
                raise FileNotFoundError("socket not created")
            if calls == 2:
                raise RuntimeError("Active compositor has no outputs")
            return self.current

        self.session.desktop.side_effect = desktop
        self.assertEqual(startup.main([]), 0)
        self.assertEqual(calls, 3)
        self.assertEqual(self.sleep.call_count, 2)
        self.lock.assert_called_once_with(self.current, self.session)
        self.assertIs(self.start.call_args.args[2], self.current)
        self.assertEqual(self.error.getvalue().count("waiting"), 1)

    def test_ready_desktop_has_no_artificial_delay(self):
        self.assertEqual(startup.main([]), 0)
        self.session.desktop.assert_called_once()
        self.sleep.assert_not_called()
        self.start.assert_called_once()

    def test_persistent_failure_expires_without_lock_or_launch(self):
        self.clock.side_effect = [0, 0, 16]
        self.session.desktop.side_effect = RuntimeError("private failure detail")
        self.assertEqual(startup.main([]), 2)
        self.assertEqual(self.session.desktop.call_count, 2)
        self.sleep.assert_called_once()
        self.lock.assert_not_called()
        self.start.assert_not_called()
        self.assertIn("desktop preflight", self.error.getvalue())
        self.assertNotIn("private failure detail", self.error.getvalue())

    def test_check_failure_is_immediate_and_read_only(self):
        self.session.desktop.side_effect = RuntimeError("private failure detail")
        self.assertEqual(startup.main(["--check"]), 2)
        self.session.desktop.assert_called_once()
        self.sleep.assert_not_called()
        self.lock.assert_not_called()
        self.start.assert_not_called()

    def test_check_success_is_read_only(self):
        with patch.object(startup, "helper_state", return_value="reuse"):
            self.assertEqual(startup.main(["--check"]), 0)
        self.sleep.assert_not_called()
        self.lock.assert_not_called()
        self.start.assert_not_called()

    def test_post_preflight_failure_is_not_retried(self):
        self.lock.side_effect = BlockingIOError("private lock path")
        self.assertEqual(startup.main([]), 2)
        self.session.desktop.assert_called_once()
        self.sleep.assert_not_called()
        self.start.assert_not_called()
        self.assertIn("startup lock", self.error.getvalue())
        self.assertNotIn("private lock path", self.error.getvalue())

    def test_diagnostic_identifies_failing_code_without_exception_payload(self):
        def private_probe(env):
            raise RuntimeError("DO_NOT_LOG_ENVIRONMENT_OR_SUBPROCESS_OUTPUT")

        self.session.desktop.side_effect = private_probe
        self.assertEqual(startup.main(["--check"]), 2)
        output = self.error.getvalue()
        self.assertIn("private_probe", output)
        self.assertIn(Path(__file__).name, output)
        self.assertIn("RuntimeError", output)
        self.assertNotIn("DO_NOT_LOG", output)


if __name__ == "__main__":
    unittest.main()
