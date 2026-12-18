import json
import tempfile
import unittest
from pathlib import Path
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


GUI = """\
let
  version = "2.23.1";
in
{
  targets.aarch64-darwin = {
    url = "https://github.com/mtgto/macSKK/releases/download/${version}/macSKK-${version}.dmg";
    sha256 = "f94ddd4d8d267bee35f7da98407b42430b7382633c51be79a299e931a45a8ade";
  };
}
"""

GUI_SIDE = """\
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;"""

LITERAL = """\
  version = "2.23.2";
  dmgUrl = "https://github.com/mtgto/macSKK/releases/download/${version}/macSKK-${version}.dmg";
  dmgSha256 = "1a5273e7b8cf51e465dc0ff8df8dd6ed77487d6eef74ea3264b931d49b4f6eb7";"""


def conflict(ours: str, theirs: str) -> str:
    return f"let\n<<<<<<< HEAD\n{ours}\n=======\n{theirs}\n>>>>>>> bump\n"


class KeepNewerVersionTest(unittest.TestCase):
    def write(self, directory: str, name: str, text: str) -> Path:
        path = Path(directory) / name
        path.write_text(text, encoding="utf-8")
        return path

    def test_keeps_the_newer_literal_version(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            hunk = conflict('version = "1.0.0";', 'version = "1.2.0";')
            path = self.write(directory, "default.nix", hunk)
            self.assertEqual(keep_newer_version(str(path)), [str(path)])
            self.assertEqual(path.read_text(encoding="utf-8"), 'let\nversion = "1.2.0";\n')

    def test_keeps_the_older_base_when_the_bump_goes_backwards(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            hunk = conflict('version = "1.2.0";', 'version = "1.0.0";')
            path = self.write(directory, "default.nix", hunk)
            keep_newer_version(str(path))
            self.assertEqual(path.read_text(encoding="utf-8"), 'let\nversion = "1.2.0";\n')

    def test_writes_a_newer_literal_into_gui_nix(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = self.write(directory, "default.nix", conflict(GUI_SIDE, LITERAL))
            gui = self.write(directory, "gui.nix", GUI)
            staged = keep_newer_version(str(path))
            self.assertEqual(staged, [str(path), str(gui)])
            self.assertEqual(path.read_text(encoding="utf-8"), f"let\n{GUI_SIDE}\n")
            written = gui.read_text(encoding="utf-8")
            self.assertIn('version = "2.23.2";', written)
            self.assertIn(
                'sha256 = "1a5273e7b8cf51e465dc0ff8df8dd6ed77487d6eef74ea3264b931d49b4f6eb7";',
                written,
            )
            self.assertNotIn('version = "2.23.1";', written)

    def test_leaves_gui_nix_when_the_literal_version_is_older(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            older = LITERAL.replace('version = "2.23.2";', 'version = "2.23.0";')
            path = self.write(directory, "default.nix", conflict(GUI_SIDE, older))
            gui = self.write(directory, "gui.nix", GUI)
            self.assertEqual(keep_newer_version(str(path)), [str(path)])
            self.assertEqual(gui.read_text(encoding="utf-8"), GUI)
            self.assertEqual(path.read_text(encoding="utf-8"), f"let\n{GUI_SIDE}\n")

    def test_updates_the_hash_when_the_version_is_unchanged(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            same = LITERAL.replace('version = "2.23.2";', 'version = "2.23.1";')
            path = self.write(directory, "default.nix", conflict(GUI_SIDE, same))
            gui = self.write(directory, "gui.nix", GUI)
            keep_newer_version(str(path))
            written = gui.read_text(encoding="utf-8")
            self.assertIn('version = "2.23.1";', written)
            self.assertIn(
                'sha256 = "1a5273e7b8cf51e465dc0ff8df8dd6ed77487d6eef74ea3264b931d49b4f6eb7";',
                written,
            )

    def test_writes_build_when_the_url_interpolates_it(self) -> None:
        gui_text = """\
let
  version = "2.23.1";
  build = "1";
in
{
  targets.aarch64-darwin = {
    url = "https://github.com/Caldis/Mos/releases/download/${version}/Mos.Versions.${version}-${build}.zip";
    sha256 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
  };
}
"""
        literal = """\
  version = "2.23.2";
  build = "2";
  zipSha256 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb";"""
        with tempfile.TemporaryDirectory() as directory:
            path = self.write(directory, "default.nix", conflict(GUI_SIDE, literal))
            gui = self.write(directory, "gui.nix", gui_text)
            keep_newer_version(str(path))
            written = gui.read_text(encoding="utf-8")
            self.assertIn('version = "2.23.2";', written)
            self.assertIn('build = "2";', written)
            self.assertIn(
                'sha256 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb";',
                written,
            )

    def test_rejects_a_build_url_when_the_hunk_has_no_build(self) -> None:
        gui_text = """\
let
  version = "2.23.1";
  build = "1";
in
{
  targets.aarch64-darwin = {
    url = "https://github.com/Caldis/Mos/releases/download/${version}/Mos.Versions.${version}-${build}.zip";
    sha256 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
  };
}
"""
        with tempfile.TemporaryDirectory() as directory:
            path = self.write(directory, "default.nix", conflict(GUI_SIDE, LITERAL))
            gui = self.write(directory, "gui.nix", gui_text)
            with self.assertRaises(ConflictError) as raised:
                keep_newer_version(str(path))
            self.assertIn("no build", str(raised.exception))
            self.assertEqual(gui.read_text(encoding="utf-8"), gui_text)

    def test_rejects_a_hunk_with_no_version(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = self.write(directory, "default.nix", conflict("name = x;", "name = y;"))
            with self.assertRaises(ConflictError) as raised:
                keep_newer_version(str(path))
            self.assertIn("no version", str(raised.exception))


if __name__ == "__main__":
    unittest.main()
