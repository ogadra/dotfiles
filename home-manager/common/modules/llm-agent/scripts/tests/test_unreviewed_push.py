import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
BLOCK = SCRIPTS / "git" / "block-unreviewed-push.sh"
LANES = SCRIPTS / "review-lanes.sh"
STAMP = SCRIPTS / "review-stamp.sh"


class UnreviewedPushTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.home = self.root / "home"
        self.home.mkdir()
        self.repo = self.root / "repo"
        self.git("init", "-b", "main", str(self.repo))
        self.git("-C", str(self.repo), "commit", "--allow-empty", "-m", "base")
        self.base = self.rev_parse("HEAD")
        self.git("-C", str(self.repo), "update-ref", "refs/remotes/origin/main", self.base)
        self.git(
            "-C",
            str(self.repo),
            "symbolic-ref",
            "refs/remotes/origin/HEAD",
            "refs/remotes/origin/main",
        )
        self.git("-C", str(self.repo), "checkout", "-b", "feature")
        (self.repo / "f").write_text("x\n")
        self.git("-C", str(self.repo), "add", "f")
        self.git("-C", str(self.repo), "commit", "-m", "change")
        self.tip = self.rev_parse("HEAD")

    def env(self) -> dict[str, str]:
        return {
            **os.environ,
            "GIT_AUTHOR_NAME": "test",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "test",
            "GIT_COMMITTER_EMAIL": "test@example.com",
            "HOME": str(self.home),
        }

    def git(self, *args: str) -> None:
        subprocess.run(["git", *args], check=True, env=self.env(), capture_output=True, text=True)

    def rev_parse(self, rev: str) -> str:
        result = subprocess.run(
            ["git", "-C", str(self.repo), "rev-parse", rev],
            check=True,
            env=self.env(),
            capture_output=True,
            text=True,
        )
        return result.stdout.strip()

    def push(self, command: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["bash", str(BLOCK)],
            input=command + "\n",
            cwd=self.repo,
            env=self.env(),
            capture_output=True,
            text=True,
            check=False,
        )

    def record(self, base: str, tip: str) -> None:
        subprocess.run(
            [
                "bash",
                "-c",
                '. "$1"; review_record "$2" "$3" "$4"',
                "record",
                str(STAMP),
                str(self.repo),
                base,
                tip,
            ],
            check=True,
            env=self.env(),
            capture_output=True,
            text=True,
        )

    def stamp_files(self, home: Path | None = None) -> list[Path]:
        root = (home or self.home) / ".llm-agent" / "review"
        if not root.is_dir():
            return []
        return [path for path in root.rglob("*") if path.is_file()]

    def test_push_without_a_review_is_blocked(self) -> None:
        result = self.push("git push -u origin feature")
        self.assertEqual(result.returncode, 2)
        self.assertIn("has not been reviewed", result.stderr)

    def test_push_of_a_reviewed_commit_is_allowed(self) -> None:
        self.record(self.base, self.tip)
        self.assertEqual(len(self.stamp_files()), 1)
        result = self.push("git push -u origin feature")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.stamp_files(), [])

    def test_review_that_starts_after_the_remote_is_blocked(self) -> None:
        self.git("-C", str(self.repo), "update-ref", "refs/remotes/origin/feature", self.base)
        (self.repo / "g").write_text("y\n")
        self.git("-C", str(self.repo), "add", "g")
        self.git("-C", str(self.repo), "commit", "-m", "second")
        tip = self.rev_parse("HEAD")
        parent = self.rev_parse("HEAD^")
        self.record(parent, tip)
        result = self.push("git push origin feature")
        self.assertEqual(result.returncode, 2)
        self.assertIn("starts after", result.stderr)
        self.assertEqual(len(self.stamp_files()), 1)

    def test_review_from_the_remote_tip_is_allowed(self) -> None:
        self.git("-C", str(self.repo), "update-ref", "refs/remotes/origin/feature", self.base)
        self.record(self.base, self.tip)
        result = self.push("git push origin feature")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unchanged_remote_needs_no_review(self) -> None:
        self.git("-C", str(self.repo), "update-ref", "refs/remotes/origin/feature", self.tip)
        result = self.push("git push origin feature")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_lanes_reject_a_context_that_omits_the_diff(self) -> None:
        context = self.root / "context"
        context.write_text("title only\n")
        result = subprocess.run(
            ["bash", str(LANES), str(self.repo), str(context), self.base],
            env=self.env(),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("does not contain git diff", result.stderr)
        self.assertEqual(self.stamp_files(), [])

    def test_lanes_do_not_record_before_the_reviewers_run(self) -> None:
        diff = subprocess.run(
            [
                "git",
                "-C",
                str(self.repo),
                "-c",
                "color.ui=false",
                "diff",
                "--no-ext-diff",
                f"{self.base}...HEAD",
            ],
            check=True,
            env=self.env(),
            capture_output=True,
            text=True,
        ).stdout
        context = self.root / "context"
        context.write_text(diff)
        home = self.root / "empty-home"
        home.mkdir()
        result = subprocess.run(
            ["bash", str(LANES), str(self.repo), str(context), self.base],
            env={**self.env(), "HOME": str(home)},
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("review policy is not readable", result.stderr)
        self.assertEqual(self.stamp_files(home), [])
