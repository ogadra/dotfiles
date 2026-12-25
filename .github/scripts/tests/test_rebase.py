import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any

from lib.errors import ConflictError, LockRegressionError
from lib.rebase import check_lock, keep_newer_version


def node(stamp: int, **inputs: str) -> dict[str, Any]:
    return {"inputs": inputs, "locked": {"lastModified": stamp}}


def lock(**nodes: dict[str, Any]) -> str:
    root = {"inputs": {"nixpkgs": "nixpkgs", "wezterm": "wezterm"}}
    return json.dumps({"nodes": {"root": root, **nodes}, "root": "root", "version": 7})


MAIN = lock(
    nixpkgs=node(100),
    wezterm=node(100, **{"flake-utils": "flake-utils"}),
    **{"flake-utils": node(50, systems="systems_2"), "systems_2": node(40)},
)


class CheckLockTest(unittest.TestCase):
    def test_accepts_inputs_dropped_by_a_newer_parent(self) -> None:
        check_lock(MAIN, lock(nixpkgs=node(100), wezterm=node(200)))

    def test_rejects_inputs_dropped_while_the_parent_stays(self) -> None:
        with self.assertRaises(LockRegressionError) as raised:
            check_lock(MAIN, lock(nixpkgs=node(100), wezterm=node(100)))
        self.assertEqual(raised.exception.inputs, ["flake-utils", "systems_2"])

    def test_rejects_a_kept_input_that_moves_backwards(self) -> None:
        branch = lock(
            nixpkgs=node(100),
            wezterm=node(200, **{"flake-utils": "flake-utils"}),
            **{"flake-utils": node(30, systems="systems_2"), "systems_2": node(40)},
        )
        with self.assertRaises(LockRegressionError) as raised:
            check_lock(MAIN, branch)
        self.assertEqual(raised.exception.inputs, ["flake-utils"])

    def test_rejects_a_dropped_root_input(self) -> None:
        branch = lock(
            wezterm=node(100, **{"flake-utils": "flake-utils"}),
            **{"flake-utils": node(50, systems="systems_2"), "systems_2": node(40)},
        )
        with self.assertRaises(LockRegressionError) as raised:
            check_lock(MAIN, branch)
        self.assertEqual(raised.exception.inputs, ["nixpkgs"])


class KeepNewerVersionTest(unittest.TestCase):
    def resolve(self, text: str) -> str:
        with TemporaryDirectory() as directory:
            path = Path(directory) / "file"
            path.write_text(text, encoding="utf-8")
            keep_newer_version(str(path))
            return path.read_text(encoding="utf-8")

    def test_keeps_the_side_whose_version_is_newer(self) -> None:
        text = '<<<<<<< HEAD\nversion = "1.2.3";\n=======\nversion = "1.2.4";\n>>>>>>> branch\n'
        self.assertEqual(self.resolve(text), 'version = "1.2.4";\n')

    def test_rejects_a_newer_side_that_lowers_another_exact_pin(self) -> None:
        text = (
            "<<<<<<< HEAD\n"
            'dev = ["mypy==2.5.0", "ruff==0.17.7"]\n'
            "=======\n"
            'dev = ["mypy==2.4.1", "ruff==0.17.8"]\n'
            ">>>>>>> branch\n"
        )
        with self.assertRaises(ConflictError) as raised:
            self.resolve(text)
        self.assertIn("mypy", str(raised.exception))

    def test_rejects_a_hunk_with_no_version(self) -> None:
        text = '<<<<<<< HEAD\nname = "dotfiles"\n=======\nname = "scripts"\n>>>>>>> branch\n'
        with self.assertRaises(ConflictError):
            self.resolve(text)


if __name__ == "__main__":
    unittest.main()
