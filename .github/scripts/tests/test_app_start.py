import os
import sys
import unittest

from check_app_start import main
from lib.app_start import start_app


class StartAppTest(unittest.TestCase):
    def test_accepts_a_command_that_stays_running(self) -> None:
        result = start_app([sys.executable, "-c", _STAY], seconds=1)
        self.assertTrue(result.ok)
        self.assertEqual(result.reason, "still running")
        self.assertFalse(_alive(int(result.output)))

    def test_rejects_a_command_that_exits(self) -> None:
        result = start_app([sys.executable, "-c", "raise SystemExit(3)"], seconds=2)
        self.assertFalse(result.ok)
        self.assertEqual(result.reason, "exited 3")

    def test_rejects_output_that_matches_the_pattern(self) -> None:
        result = start_app(
            [sys.executable, "-c", _MATCH],
            seconds=5,
            fail_pattern="fatal: Error:",
        )
        self.assertFalse(result.ok)
        self.assertEqual(result.reason, "output matched fatal: Error:")
        self.assertIn("fatal: Error: boom", result.output)

    def test_rejects_a_non_positive_duration(self) -> None:
        with self.assertRaises(ValueError):
            start_app([sys.executable, "-c", "pass"], seconds=0)

    def test_cli_fails_when_the_command_exits(self) -> None:
        code = main(["--seconds", "2", "--", sys.executable, "-c", "raise SystemExit(1)"])
        self.assertEqual(code, 1)


_STAY = "import os, time; print(os.getpid(), flush=True); time.sleep(30)"
_MATCH = "print('fatal: Error: boom', flush=True); import time; time.sleep(30)"


def _alive(pid: int) -> bool:
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    return True


if __name__ == "__main__":
    unittest.main()
