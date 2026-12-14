import json
import os
import tempfile
import unittest
from pathlib import Path
from urllib.parse import quote

from gui_app_versions import github_output
from lib.gui_apps import (
    DARWIN,
    FILE_APPS,
    LINUX,
    LOCKS,
    NIX_APPS,
    Launch,
    LaunchJob,
    NixApp,
    Pin,
    apps_for_lock,
    build_expr,
    changed_launches,
    file_version,
    flake_url,
    job_from_json,
    parse_pin,
    pins_differ,
    versions_expr,
)

ROOT = Path(__file__).resolve().parents[3]
REV_A = "0239e8531fa85b5e6c75eb4bac462c20a9aae230"
REV_B = "81aaf405385a4a2b475fa9983647adf5e057f87b"
NAR_A = "sha256-yWdn0ZJynCd2MH6Phnh4CBRNBgvkEQt07eGAvPh0yQ8="
NAR_B = "sha256-AZFmkgxVzf8pAhn1IBXYyU2NJbHI5o0zg+6ptEIfHbA="
NAR_SLASH = "sha256-abc/def+ghi="


def pin(rev: str = REV_A, nar_hash: str = NAR_A) -> Pin:
    return Pin("NixOS", "nixpkgs", rev, nar_hash)


def both_pins(rev: str = REV_A, nar_hash: str = NAR_A) -> dict[str, Pin]:
    return {name: pin(rev, nar_hash) for name in LOCKS}


def nixpkgs_at(rev: str, nar_hash: str) -> dict[str, Pin]:
    pins = both_pins()
    pins["nixpkgs"] = pin(rev, nar_hash)
    return pins


def file_texts(version: str = "1") -> dict[str, str]:
    texts: dict[str, str] = {}
    for app in FILE_APPS:
        if app.kind == "nix":
            texts[app.name] = f'version = "{version}";\n'
        else:
            texts[app.name] = f'{{"version": "{version}"}}\n'
    return texts


def same_versions(lock: str, version: str = "1") -> dict[str, tuple[str, str]]:
    return {app.name: (version, version) for app in NIX_APPS if app.lock == lock}


class VersionParseTest(unittest.TestCase):
    def test_reads_one_quoted_nix_assignment(self) -> None:
        text = 'let\n  version = "1.25.0";\n  defaultsProfile = {\n    version = 19;\n  };\n'
        self.assertEqual(file_version(text, "nix"), "1.25.0")

    def test_rejects_zero_or_two_assignments(self) -> None:
        with self.assertRaises(ValueError):
            file_version("version = 19;\n", "nix")
        with self.assertRaises(ValueError):
            file_version('version = "1";\nversion = "2";\n', "nix")

    def test_reads_one_json_version(self) -> None:
        self.assertEqual(file_version('{"version": "0.1.2"}\n', "json"), "0.1.2")

    def test_catalog_files_have_one_version(self) -> None:
        for app in FILE_APPS:
            version = file_version((ROOT / app.path).read_text(encoding="utf-8"), app.kind)
            self.assertNotEqual(version, "")
        rancher = next(app for app in FILE_APPS if app.name == "rancher-desktop")
        parsed = file_version((ROOT / rancher.path).read_text(encoding="utf-8"), rancher.kind)
        self.assertNotEqual(parsed, "19")

    def test_raycast_is_not_in_the_catalog(self) -> None:
        names = {app.name for app in FILE_APPS} | {app.name for app in NIX_APPS}
        self.assertNotIn("raycast", names)


class LockParseTest(unittest.TestCase):
    def test_reads_a_github_pin(self) -> None:
        text = json.dumps(
            {
                "nodes": {
                    "nixpkgs": {
                        "locked": {
                            "type": "github",
                            "owner": "NixOS",
                            "repo": "nixpkgs",
                            "rev": REV_A,
                            "narHash": NAR_B,
                        }
                    }
                }
            }
        )
        self.assertEqual(parse_pin(text, "nixpkgs"), pin(REV_A, NAR_B))

    def test_rejects_a_missing_or_non_github_node(self) -> None:
        with self.assertRaises(ValueError):
            parse_pin('{"nodes": {}}', "nixpkgs")
        text = json.dumps(
            {
                "nodes": {
                    "nixpkgs": {
                        "locked": {
                            "type": "tarball",
                            "owner": "NixOS",
                            "repo": "nixpkgs",
                            "rev": REV_A,
                            "narHash": NAR_A,
                        }
                    }
                }
            }
        )
        with self.assertRaises(ValueError):
            parse_pin(text, "nixpkgs")

    def test_rejects_a_rev_that_is_not_40_hex_characters(self) -> None:
        with self.assertRaises(ValueError):
            pin("abc", NAR_A)

    def test_repo_lock_parses(self) -> None:
        text = (ROOT / "flake.lock").read_text(encoding="utf-8")
        for name in LOCKS:
            parsed = parse_pin(text, name)
            self.assertEqual(parsed.owner, "NixOS")
            self.assertEqual(parsed.repo, "nixpkgs")

    def test_pins_differ_when_either_lock_changes(self) -> None:
        base = both_pins()
        self.assertFalse(pins_differ(base, both_pins()))
        head = both_pins()
        head["nixpkgs-discord"] = pin(REV_B, NAR_B)
        self.assertTrue(pins_differ(base, head))


class ExprTest(unittest.TestCase):
    def test_flake_url_percent_encodes_the_sri(self) -> None:
        url = flake_url(pin(REV_B, NAR_B))
        self.assertEqual(
            url,
            f"github:NixOS/nixpkgs/{REV_B}?narHash={quote(NAR_B, safe='')}",
        )
        self.assertNotIn("+", url)
        self.assertNotIn("=", url.split("narHash=", 1)[1])

    def test_versions_expr_quotes_attrs_and_imports_each_system_once(self) -> None:
        expr = versions_expr(pin(REV_A, NAR_SLASH), apps_for_lock("nixpkgs"))
        self.assertIn(quote(NAR_SLASH, safe=""), expr)
        self.assertNotIn("+", expr)
        self.assertIn('linux."google-chrome".version', expr)
        self.assertIn('darwin."emacs-macport".version', expr)
        self.assertIn('darwin."_1password-gui".version', expr)
        self.assertEqual(expr.count("import flake.outPath"), 2)
        self.assertIn("config.allowUnfree = true", expr)

    def test_versions_expr_rejects_an_unknown_system(self) -> None:
        app = NixApp("hello", "nixpkgs", "aarch64-linux", "hello", None)
        with self.assertRaises(ValueError):
            versions_expr(pin(), (app,))

    def test_build_expr_quotes_the_attribute(self) -> None:
        job = LaunchJob(
            "onepassword",
            "NixOS",
            "nixpkgs",
            REV_A,
            NAR_A,
            LINUX,
            "_1password-gui",
            None,
            "1password",
            (),
            "",
        )
        expr = build_expr(job, ROOT)
        self.assertIn('pkgs."_1password-gui"', expr)
        self.assertIn(quote(NAR_A, safe=""), expr)

    def test_build_expr_calls_the_asyar_package(self) -> None:
        job = LaunchJob(
            "asyar",
            "NixOS",
            "nixpkgs",
            REV_A,
            NAR_B,
            LINUX,
            None,
            "home-manager/common/apps/asyar/package.nix",
            "asyar",
            (),
            "",
        )
        expr = build_expr(job, ROOT)
        package = (ROOT / "home-manager/common/apps/asyar/package.nix").resolve().as_posix()
        self.assertIn(f"pkgs.callPackage (/. + {json.dumps(package)}) {{ }}", expr)
        self.assertIn("%2B", expr)

    def test_build_expr_rejects_a_path_outside_the_repo(self) -> None:
        job = LaunchJob(
            "asyar",
            "NixOS",
            "nixpkgs",
            REV_A,
            NAR_A,
            LINUX,
            None,
            "../package.nix",
            "asyar",
            (),
            "",
        )
        with self.assertRaises(ValueError):
            build_expr(job, ROOT)


class ChangeSelectionTest(unittest.TestCase):
    def test_same_versions_launch_nothing(self) -> None:
        report = changed_launches(
            base_files=file_texts(),
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=both_pins(),
            nix_versions={},
        )
        self.assertEqual(report.launches, ())
        self.assertIn("chrome: rev unchanged", report.lines)
        self.assertIn("asyar: 1", report.lines)

    def test_a_nixpkgs_version_change_launches_only_that_linux_app(self) -> None:
        versions = same_versions("nixpkgs")
        versions["chrome"] = ("1", "2")
        report = changed_launches(
            base_files=file_texts(),
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=nixpkgs_at(REV_B, NAR_B),
            nix_versions=versions,
        )
        self.assertEqual([job.name for job in report.launches], ["chrome"])
        job = report.launches[0]
        self.assertEqual(job.attr, "google-chrome")
        self.assertEqual(job.bin, "google-chrome-stable")
        self.assertEqual(job.args, ("--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"))
        self.assertEqual(job.rev, REV_B)
        self.assertEqual(job.fail_pattern, "")

    def test_an_unchanged_version_on_a_new_pin_does_not_launch(self) -> None:
        report = changed_launches(
            base_files=file_texts(),
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=nixpkgs_at(REV_B, NAR_B),
            nix_versions=same_versions("nixpkgs"),
        )
        self.assertEqual(report.launches, ())
        self.assertIn("emacs: 1", report.lines)
        self.assertIn("discord: rev unchanged", report.lines)

    def test_a_darwin_only_version_change_does_not_launch(self) -> None:
        versions = same_versions("nixpkgs")
        versions["chrome-macos"] = ("1", "2")
        versions["1password"] = ("8", "9")
        report = changed_launches(
            base_files=file_texts(),
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=nixpkgs_at(REV_B, NAR_B),
            nix_versions=versions,
        )
        self.assertEqual(report.launches, ())
        self.assertIn("chrome-macos: 1 -> 2", report.lines)
        self.assertIn("1password: 8 -> 9", report.lines)

    def test_discord_uses_its_own_lock_and_fail_pattern(self) -> None:
        head = both_pins()
        head["nixpkgs-discord"] = pin(REV_B, NAR_B)
        report = changed_launches(
            base_files=file_texts(),
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=head,
            nix_versions={"discord": ("1.0.171", "1.0.172")},
        )
        self.assertEqual([job.name for job in report.launches], ["discord"])
        self.assertEqual(report.launches[0].fail_pattern, "fatal: Error:")
        self.assertEqual(report.launches[0].attr, "discord")
        self.assertIn("chrome: rev unchanged", report.lines)

    def test_a_missing_eval_version_raises(self) -> None:
        with self.assertRaises(ValueError):
            changed_launches(
                base_files=file_texts(),
                head_files=file_texts(),
                base_pins=both_pins(),
                head_pins=both_pins(REV_B, NAR_B),
                nix_versions={},
            )

    def test_asyar_launches_from_the_head_nixpkgs_pin(self) -> None:
        head_files = file_texts()
        head_files["asyar"] = '{"version": "0.1.3"}\n'
        report = changed_launches(
            base_files=file_texts(),
            head_files=head_files,
            base_pins=both_pins(REV_B, NAR_B),
            head_pins=both_pins(REV_B, NAR_B),
            nix_versions={},
        )
        self.assertEqual([job.name for job in report.launches], ["asyar"])
        job = report.launches[0]
        self.assertEqual(job.package, "home-manager/common/apps/asyar/package.nix")
        self.assertEqual(job.rev, REV_B)
        self.assertEqual(job.bin, "asyar")
        self.assertEqual(job.args, ())

    def test_a_macos_file_version_change_does_not_launch(self) -> None:
        head_files = file_texts()
        head_files["discord-macos"] = 'version = "0.0.425";\n'
        head_files["alt-tab"] = 'version = "11.12.0";\n'
        report = changed_launches(
            base_files=file_texts(),
            head_files=head_files,
            base_pins=both_pins(),
            head_pins=both_pins(),
            nix_versions={},
        )
        self.assertEqual(report.launches, ())
        self.assertIn("discord-macos: 1 -> 0.0.425", report.lines)
        self.assertNotIn("discord: 1 -> 0.0.425", report.lines)

    def test_the_same_version_text_with_other_edits_does_not_launch(self) -> None:
        head_files = file_texts()
        head_files["asyar"] = '{ "version" : "1" }\n'
        report = changed_launches(
            base_files=file_texts(),
            head_files=head_files,
            base_pins=both_pins(),
            head_pins=both_pins(),
            nix_versions={},
        )
        self.assertEqual(report.launches, ())

    def test_an_added_file_counts_as_a_change(self) -> None:
        base_files: dict[str, str | None] = dict(file_texts())
        base_files["shottr"] = None
        report = changed_launches(
            base_files=base_files,
            head_files=file_texts(),
            base_pins=both_pins(),
            head_pins=both_pins(),
            nix_versions={},
        )
        self.assertIn("shottr: absent -> 1", report.lines)
        self.assertEqual(report.launches, ())


class JobJsonTest(unittest.TestCase):
    def test_round_trip(self) -> None:
        job = LaunchJob(
            "vscode",
            "NixOS",
            "nixpkgs",
            REV_A,
            NAR_A,
            LINUX,
            "vscode",
            None,
            "code",
            ("--no-sandbox", "--wait"),
            "",
        )
        self.assertEqual(job_from_json(job.to_json()), job)

    def test_rejects_unknown_keys_and_a_non_linux_system(self) -> None:
        job = LaunchJob(
            "emacs",
            "NixOS",
            "nixpkgs",
            REV_A,
            NAR_A,
            LINUX,
            "emacs-pgtk",
            None,
            "emacs",
            (),
            "",
        )
        body = job.to_json()
        body["extra"] = 1
        with self.assertRaises(ValueError):
            job_from_json(body)
        body.pop("extra")
        body["system"] = DARWIN
        with self.assertRaises(ValueError):
            job_from_json(body)

    def test_launch_args_match_the_catalog(self) -> None:
        by_name = {app.name: app.launch for app in NIX_APPS}
        self.assertEqual(
            by_name["wezterm"], Launch("wezterm", ("start", "--always-new-process"), "")
        )
        self.assertEqual(by_name["espanso"], Launch("espanso", ("daemon",), ""))
        self.assertIsNone(by_name["emacs-macos"])


class GithubOutputTest(unittest.TestCase):
    def test_requires_github_output(self) -> None:
        previous = os.environ.pop("GITHUB_OUTPUT", None)
        try:
            with self.assertRaises(RuntimeError):
                github_output("matrix", "[]")
        finally:
            if previous is not None:
                os.environ["GITHUB_OUTPUT"] = previous

    def test_appends_one_line(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "output.txt"
            path.write_text("keep=1\n", encoding="utf-8")
            previous = os.environ.get("GITHUB_OUTPUT")
            os.environ["GITHUB_OUTPUT"] = str(path)
            try:
                github_output("matrix", "[]")
                with self.assertRaises(RuntimeError):
                    github_output("matrix", "[\n]")
            finally:
                if previous is None:
                    os.environ.pop("GITHUB_OUTPUT", None)
                else:
                    os.environ["GITHUB_OUTPUT"] = previous
            self.assertEqual(path.read_text(encoding="utf-8"), "keep=1\nmatrix=[]\n")


if __name__ == "__main__":
    unittest.main()
