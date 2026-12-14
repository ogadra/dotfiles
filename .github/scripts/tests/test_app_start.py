import os
import sys
import tempfile
import time
import unittest
from pathlib import Path

from check_app_start import main
from lib.app_start import start_app


class StartAppTest(unittest.TestCase):
    def test_rejects_a_non_positive_duration_or_an_empty_command(self) -> None:
        with self.assertRaises(ValueError):
            start_app([sys.executable, "-c", "print(1)"], 0, None)
        with self.assertRaises(ValueError):
            start_app([], 1, None)
        with self.assertRaises(ValueError):
            start_app([sys.executable, "-c", "print(1)"], 1, "")

    def test_fails_when_the_process_exits(self) -> None:
        with self.assertRaises(RuntimeError) as caught:
            start_app([sys.executable, "-c", "raise SystemExit(1)"], 2, None)
        self.assertIn("exited 1", str(caught.exception))

    def test_fails_when_the_log_matches(self) -> None:
        script = "import time; print('fatal: Error: boom', flush=True); time.sleep(30)"
        with self.assertRaises(RuntimeError) as caught:
            start_app([sys.executable, "-c", script], 3, "fatal: Error:")
        self.assertIn("fatal: Error: boom", str(caught.exception))

    def test_reports_a_process_that_stays_up_and_then_stops_it(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            pidfile = Path(directory) / "pid"
            script = (
                "import os, pathlib, sys, time; "
                "pathlib.Path(sys.argv[1]).write_text(str(os.getpid())); "
                "time.sleep(30)"
            )
            message = start_app([sys.executable, "-c", script, str(pidfile)], 1, None)
            self.assertEqual(message, "still running")
            pid = int(pidfile.read_text(encoding="utf-8"))
            self._wait_until_dead(pid)

    def test_cli_requires_a_command_after_double_dash(self) -> None:
        self.assertEqual(main(["--seconds", "1"]), 2)
        code = main(["--seconds", "2", "--", sys.executable, "-c", "raise SystemExit(1)"])
        self.assertEqual(code, 1)

    def _wait_until_dead(self, pid: int) -> None:
        for _ in range(50):
            try:
                os.kill(pid, 0)
            except ProcessLookupError:
                return
            time.sleep(0.05)
        self.fail(f"{pid} is still running")


if __name__ == "__main__":
    unittest.main()
