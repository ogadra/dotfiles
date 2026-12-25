import os
import plistlib
import subprocess
import sys
import tempfile
import time
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

import gui_app_versions
from check_app_start import main
from lib.app_start import start_app
from lib.darwin_app import bundle_executable, extract_app, fetchurl_expr, stage_bundle


class FontconfigTest(unittest.TestCase):
    def test_points_fontconfig_at_a_private_copy(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            source.mkdir()
            (source / "One.ttf").write_bytes(b"font")
            home = root / "home"
            home.mkdir()
            conf = Path(gui_app_versions.isolate_fontconfig(home, source))
            text = conf.read_text(encoding="utf-8")
            self.assertTrue((home / "fonts" / "One.ttf").is_file())
            self.assertIn(str(home / "fonts"), text)
            self.assertIn(str(home / ".cache" / "fontconfig"), text)

    def test_rejects_a_missing_font_directory(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            with self.assertRaises(RuntimeError):
                gui_app_versions.isolate_fontconfig(root / "home", root / "missing")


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

    def test_includes_the_output_when_the_process_exits(self) -> None:
        script = (
            "import sys; print('stdout trap', flush=True); "
            "print('stderr trap', file=sys.stderr, flush=True); "
            "raise SystemExit(133)"
        )
        with self.assertRaises(RuntimeError) as caught:
            start_app([sys.executable, "-c", script], 2, None)
        message = str(caught.exception)
        self.assertIn("exited 133", message)
        self.assertIn("stdout trap", message)
        self.assertIn("stderr trap", message)

    def test_keeps_the_end_of_a_long_exit_log(self) -> None:
        script = (
            "import sys; sys.stdout.write('x' * 5000 + 'END\\n'); sys.stdout.flush(); "
            "raise SystemExit(133)"
        )
        with self.assertRaises(RuntimeError) as caught:
            start_app([sys.executable, "-c", script], 2, None)
        message = str(caught.exception)
        self.assertIn("END", message)
        self.assertNotIn("x" * 4000, message)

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

    def test_temp_home_keeps_the_vscode_socket_within_103_chars(self) -> None:
        long_tmp = "/var/folders/td/" + ("a" * 40) + "/T"
        with patch.dict(os.environ, {"TMPDIR": long_tmp}):
            home = gui_app_versions._app_tempdir("app-start-home-")
        try:
            sock = home.resolve() / "Library/Application Support/Code/1.15-main.sock"
            self.assertLessEqual(len(str(sock)), 103)
            self.assertFalse(str(home.resolve()).startswith("/var/folders/"))
        finally:
            home.rmdir()

    def _wait_until_dead(self, pid: int) -> None:
        for _ in range(50):
            try:
                os.kill(pid, 0)
            except ProcessLookupError:
                return
            time.sleep(0.05)
        self.fail(f"{pid} is still running")


class RetryTest(unittest.TestCase):
    def test_a_network_failure_waits_and_retries(self) -> None:
        result, sleeps = self._run([_failed("unable to download"), _ok()])
        self.assertEqual(result.returncode, 0)
        self.assertEqual(sleeps, [30])

    def test_a_build_error_does_not_retry(self) -> None:
        result, sleeps = self._run([_failed("attribute missing")])
        self.assertEqual(result.returncode, 1)
        self.assertEqual(sleeps, [])

    def test_the_last_network_failure_stops_after_three_waits(self) -> None:
        result, sleeps = self._run([_failed("curl error") for _ in range(4)])
        self.assertEqual(result.returncode, 1)
        self.assertEqual(sleeps, [30, 60, 120])

    def _run(
        self, results: list[subprocess.CompletedProcess[str]]
    ) -> tuple[subprocess.CompletedProcess[str], list[float]]:
        pending = iter(results)
        sleeps: list[float] = []

        def fake_run(*_args: object, **_kwargs: object) -> subprocess.CompletedProcess[str]:
            return next(pending)

        with patch("gui_app_versions.subprocess.run", fake_run):
            result = gui_app_versions.run_retry(["nix", "build"], sleeps.append)
        return result, sleeps


class DarwinBundleTest(unittest.TestCase):
    def test_fetchurl_expr_quotes_the_url_and_hash(self) -> None:
        expr = fetchurl_expr("https://example.com/a.zip", "ab" * 32)
        self.assertIn('url = "https://example.com/a.zip";', expr)
        self.assertIn(f'sha256 = "{"ab" * 32}";', expr)

    def test_bundle_executable_reads_the_plist(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            app = Path(directory) / "AltTab.app"
            macos = app / "Contents" / "MacOS"
            macos.mkdir(parents=True)
            (macos / "AltTab").write_text("", encoding="utf-8")
            (app / "Contents" / "Info.plist").write_bytes(
                plistlib.dumps({"CFBundleExecutable": "AltTab"}, fmt=plistlib.FMT_XML)
            )
            self.assertEqual(bundle_executable(app), macos / "AltTab")
            (app / "Contents" / "Info.plist").write_bytes(plistlib.dumps({}, fmt=plistlib.FMT_XML))
            with self.assertRaises(RuntimeError):
                bundle_executable(app)

    def test_zip_extracts_the_named_app(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            archive = root / "AltTab.zip"
            with zipfile.ZipFile(archive, "w") as handle:
                handle.writestr("AltTab.app/Contents/Info.plist", "x")
            found = extract_app(archive, "zip", "AltTab.app", root / "out")
            self.assertTrue((found / "Contents" / "Info.plist").is_file())
            with self.assertRaises(RuntimeError):
                extract_app(archive, "tar", "AltTab.app", root / "other")

    def test_stage_bundle_makes_the_copy_writable_before_clearing_quarantine(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "Visual Studio Code.app"
            contents = source / "Contents"
            contents.mkdir(parents=True)
            plist = contents / "Info.plist"
            plist.write_text("x", encoding="utf-8")
            plist.chmod(0o444)
            contents.chmod(0o555)
            commands: list[list[str]] = []
            real_run = subprocess.run

            def fake_run(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
                commands.append(command)
                if command[0] == "chmod":
                    return real_run(command, check=False, capture_output=True, text=True)
                return subprocess.CompletedProcess(command, 0, "", "")

            with patch("lib.darwin_app.subprocess.run", fake_run):
                staged = stage_bundle(source, root / "stage")
            self.assertEqual(
                commands,
                [
                    ["chmod", "-R", "u+w", str(staged)],
                    ["xattr", "-dr", "com.apple.quarantine", str(staged)],
                ],
            )
            self.assertTrue(os.access(staged / "Contents" / "Info.plist", os.W_OK))


def _failed(stderr: str) -> subprocess.CompletedProcess[str]:
    return subprocess.CompletedProcess(["nix"], 1, "", stderr)


def _ok() -> subprocess.CompletedProcess[str]:
    return subprocess.CompletedProcess(["nix"], 0, "/nix/store/x", "")


if __name__ == "__main__":
    unittest.main()
