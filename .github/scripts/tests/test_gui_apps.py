import json
import os
import tempfile
import unittest
from pathlib import Path
from urllib.parse import quote

from gui_app_versions import github_output
from lib.gui_apps import (
    DARWIN,
    LINUX,
    LOCKS,
    Job,
    Lock,
    Pin,
    Spec,
    Target,
    build_expr,
    changed_launches,
    decisions,
    display_targets,
    flake_url,
    job_from_json,
    job_json,
    make_app_target,
    make_archive_target,
    make_job,
    make_lock,
    make_pin,
    make_spec,
    make_target,
    metadata_expr,
    nix_path,
    parse_pin,
    parse_spec,
    pins_differ,
    versions_expr,
)

ROOT = Path(__file__).resolve().parents[3]
REV_A = "0239e8531fa85b5e6c75eb4bac462c20a9aae230"
REV_B = "81aaf405385a4a2b475fa9983647adf5e057f87b"
NAR_A = "sha256-yWdn0ZJynCd2MH6Phnh4CBRNBgvkEQt07eGAvPh0yQ8="
NAR_B = "sha256-AZFmkgxVzf8pAhn1IBXYyU2NJbHI5o0zg+6ptEIfHbA="
NAR_SLASH = "sha256-abc/def+ghi="
ELECTRON = ("--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage")
CHROME = "home-manager/common/apps/chrome/gui.nix"
DISCORD = "home-manager/common/apps/discord/gui.nix"
ASYAR = "home-manager/common/apps/asyar/gui.nix"
MANIFEST = "home-manager/common/apps/asyar/manifest.json"
PACKAGE = "home-manager/common/apps/asyar/package.nix"
PASSWORD = "home-manager/common/apps/1password/gui.nix"

LITERALS = {
    "home-manager/common/apps/alt-tab/gui.nix",
    "home-manager/common/apps/dbeaver/gui.nix",
    "home-manager/common/apps/hammerspoon/gui.nix",
    "home-manager/common/apps/karabiner/gui.nix",
    "home-manager/common/apps/macskk/gui.nix",
    "home-manager/common/apps/mos/gui.nix",
    "home-manager/common/apps/rancher-desktop/gui.nix",
    "home-manager/common/apps/shottr/gui.nix",
    DISCORD,
    "home-manager/common/apps/espanso/gui.nix",
}
BINS = {
    ASYAR: "asyar",
    CHROME: "google-chrome-stable",
    DISCORD: "discord",
    "home-manager/common/apps/editor/emacs/gui.nix": "emacs",
    "home-manager/common/apps/editor/vscode/gui.nix": "code",
    "home-manager/common/apps/espanso/gui.nix": "espanso",
    "home-manager/common/apps/obs/gui.nix": "obs",
    "home-manager/common/apps/spotify/gui.nix": "spotify",
    "home-manager/common/apps/terminal/wezterm/gui.nix": "wezterm",
}


def pin(rev: str = REV_A, nar_hash: str = NAR_A) -> Pin:
    return make_pin("NixOS", "nixpkgs", rev, nar_hash)


def both_pins(rev: str = REV_A, nar_hash: str = NAR_A) -> dict[str, Pin]:
    return {name: pin(rev, nar_hash) for name in LOCKS}


def nixpkgs_at(rev: str, nar_hash: str) -> dict[str, Pin]:
    pins = both_pins()
    pins["nixpkgs"] = pin(rev, nar_hash)
    return pins


def launch(
    system: str, bin_name: str, args: tuple[str, ...] = (), fail: str | None = None
) -> Target:
    return make_target(system, "launch", bin_name, args, fail)


def compare(system: str) -> Target:
    return make_target(system, "compare", None, (), None)


def chrome_spec() -> Spec:
    return make_spec(
        CHROME, ("nixpkgs",), (), (launch(LINUX, "google-chrome-stable", ELECTRON), compare(DARWIN))
    )


def discord_spec() -> Spec:
    return make_spec(
        DISCORD,
        ("nixpkgs-discord",),
        (),
        (launch(LINUX, "discord", ELECTRON, "fatal: Error:"), compare(DARWIN)),
    )


def asyar_spec() -> Spec:
    return make_spec(
        ASYAR, ("nixpkgs",), (MANIFEST, PACKAGE), (launch(LINUX, "asyar"), compare(DARWIN))
    )


def report_for(
    head: dict[str, Spec],
    base: dict[str, Spec | None],
    *,
    gui_differs: dict[str, bool],
    base_files: dict[str, str | None] | None = None,
    head_files: dict[str, str] | None = None,
    helper_differs: bool = False,
    base_pins: dict[str, Pin] | None = None,
    head_pins: dict[str, Pin] | None = None,
    versions: dict[str, tuple[str, str]] | None = None,
) -> tuple[tuple[str, ...], tuple[Job, ...]]:
    return changed_launches(
        head=head,
        base=base,
        gui_differs=gui_differs,
        base_files={} if base_files is None else base_files,
        head_files={} if head_files is None else head_files,
        helper_differs=helper_differs,
        base_pins=both_pins() if base_pins is None else base_pins,
        head_pins=both_pins() if head_pins is None else head_pins,
        versions={} if versions is None else versions,
    )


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
            self.assertEqual(parsed["owner"], "NixOS")
            self.assertEqual(parsed["repo"], "nixpkgs")

    def test_pins_differ_when_either_lock_changes(self) -> None:
        base = both_pins()
        self.assertFalse(pins_differ(base, both_pins()))
        head = both_pins()
        head["nixpkgs-discord"] = pin(REV_B, NAR_B)
        self.assertTrue(pins_differ(base, head))


class NameTest(unittest.TestCase):
    def test_a_launch_keeps_the_directory_and_darwin_gets_a_suffix(self) -> None:
        names = {target["name"] for target in display_targets(chrome_spec())}
        self.assertEqual(names, {"chrome", "chrome-macos"})

    def test_compare_only_targets_are_named_by_system(self) -> None:
        spec = make_spec(PASSWORD, ("nixpkgs",), (), (compare(LINUX), compare(DARWIN)))
        names = {target["name"] for target in display_targets(spec)}
        self.assertEqual(names, {"1password-linux", "1password-macos"})

    def test_one_target_keeps_the_directory_name(self) -> None:
        emacs = make_spec(
            "home-manager/common/apps/editor/emacs/gui.nix",
            ("nixpkgs",),
            (),
            (launch(LINUX, "emacs"),),
        )
        alt = make_spec("home-manager/common/apps/alt-tab/gui.nix", (), (), (compare(DARWIN),))
        self.assertEqual(display_targets(emacs)[0]["name"], "emacs")
        self.assertEqual(display_targets(alt)[0]["name"], "alt-tab")

    def test_duplicate_names_raise(self) -> None:
        other = "home-manager/common/apps/editor/chrome/gui.nix"
        with self.assertRaises(ValueError):
            decisions(
                head={
                    CHROME: chrome_spec(),
                    other: make_spec(other, ("nixpkgs",), (), (launch(LINUX, "chrome"),)),
                },
                base={CHROME: None, other: None},
                gui_differs={CHROME: True, other: True},
                base_files={},
                head_files={},
                helper_differs=False,
                base_pins=both_pins(),
                head_pins=both_pins(),
            )

    def test_parse_spec_rejects_unknown_keys_and_an_empty_pattern(self) -> None:
        with self.assertRaises(ValueError):
            parse_spec(CHROME, {"locks": [], "files": [], "targets": {}, "extra": 1})
        body = {
            "locks": ["nixpkgs", "nixpkgs"],
            "files": [],
            "targets": {"x86_64-linux": {"kind": "compare"}},
        }
        with self.assertRaises(ValueError):
            parse_spec(CHROME, body)
        launch_body: dict[str, object] = {
            "kind": "launch",
            "bin": "chrome",
            "args": [],
            "failPattern": "",
            "app": None,
            "format": None,
            "url": None,
            "sha256": None,
        }
        with self.assertRaises(ValueError):
            parse_spec(CHROME, {"locks": [], "files": [], "targets": {"x86_64-linux": launch_body}})
        previous = {
            "kind": "launch",
            "bin": "chrome",
            "args": ["--no-sandbox"],
            "failPattern": None,
        }
        parsed = parse_spec(
            CHROME, {"locks": [], "files": [], "targets": {"x86_64-linux": previous}}
        )
        target = parsed["targets"][0]
        self.assertEqual(target["bin"], "chrome")
        self.assertIsNone(target["app"])
        self.assertIsNone(target["format"])


class ExprTest(unittest.TestCase):
    def test_flake_url_percent_encodes_the_sri(self) -> None:
        url = flake_url(pin(REV_B, NAR_B))
        self.assertEqual(url, f"github:NixOS/nixpkgs/{REV_B}?narHash={quote(NAR_B, safe='')}")
        self.assertNotIn("+", url)
        self.assertNotIn("=", url.split("narHash=", 1)[1])

    def test_metadata_expr_does_not_fetch_a_flake(self) -> None:
        expr = metadata_expr(ROOT, (CHROME,))
        self.assertIn("gui.describe", expr)
        self.assertIn("import (/. + ", expr)
        self.assertNotIn("getFlake", expr)

    def test_versions_expr_fetches_only_the_locks_a_target_uses(self) -> None:
        targets = display_targets(discord_spec())
        expr = versions_expr(ROOT, targets, both_pins(REV_B, NAR_SLASH), ROOT)
        self.assertIn(quote(NAR_SLASH, safe=""), expr)
        self.assertNotIn("+", expr.split("narHash=", 1)[1].split('"', 1)[0])
        self.assertIn("nixpkgs-discord = (builtins.getFlake", expr)
        self.assertIn('nixpkgs = throw "nixpkgs is unused"', expr)
        self.assertIn("gui.versionOf", expr)
        self.assertIn('pkgsBySystem."x86_64-linux"', expr)
        self.assertIn('pkgsBySystem."aarch64-darwin"', expr)
        self.assertIn("config.allowUnfree = true", expr)

    def test_versions_expr_reads_gui_app_from_the_given_root(self) -> None:
        targets = display_targets(discord_spec())
        gui_root = Path("/tmp/gui-root")
        expr = versions_expr(ROOT, targets, both_pins(REV_B, NAR_SLASH), gui_root)
        self.assertIn(nix_path(gui_root / "lib/gui-app.nix"), expr)
        self.assertIn(nix_path(ROOT / DISCORD), expr)

    def test_build_expr_imports_the_app_file_and_leaves_unused_locks_lazy(self) -> None:
        job = _job(
            "discord",
            DISCORD,
            "discord",
            ELECTRON,
            "fatal: Error:",
            "nixpkgs-discord",
            REV_B,
            NAR_B,
        )
        expr = build_expr(job, ROOT)
        self.assertIn("gui.packageOf", expr)
        self.assertIn(quote(NAR_B, safe=""), expr)
        self.assertNotIn("+", expr.split("narHash=", 1)[1].split('"', 1)[0])
        self.assertIn('nixpkgs = throw "nixpkgs is unused"', expr)
        self.assertIn("home-manager/common/apps/discord/gui.nix", expr)

    def test_build_expr_rejects_a_path_outside_the_repo(self) -> None:
        with self.assertRaises(ValueError):
            make_job(
                "asyar",
                "../gui.nix",
                LINUX,
                "asyar",
                (),
                None,
                (_lock("nixpkgs"),),
                None,
                None,
                None,
                None,
            )


class ChangeSelectionTest(unittest.TestCase):
    def test_a_new_gui_file_with_the_same_inputs_does_not_launch(self) -> None:
        lines, jobs = report_for(
            {CHROME: chrome_spec()}, {CHROME: None}, gui_differs={CHROME: True}, helper_differs=True
        )
        self.assertEqual(jobs, ())
        self.assertIn("chrome: unchanged", lines)
        self.assertIn("chrome-macos: unchanged", lines)

    def test_a_new_gui_file_with_a_changed_source_raises(self) -> None:
        with self.assertRaises(ValueError):
            report_for(
                {ASYAR: asyar_spec()},
                {ASYAR: None},
                gui_differs={ASYAR: True},
                base_files={MANIFEST: None, PACKAGE: "same"},
                head_files={MANIFEST: "new", PACKAGE: "same"},
            )

    def test_a_new_file_launches_when_only_its_lock_changes_the_version(self) -> None:
        _, jobs = report_for(
            {CHROME: chrome_spec()},
            {CHROME: None},
            gui_differs={CHROME: True},
            head_pins=nixpkgs_at(REV_B, NAR_B),
            versions={"chrome": ("1", "2"), "chrome-macos": ("1", "1")},
        )
        self.assertEqual([job["name"] for job in jobs], ["chrome"])
        job = jobs[0]
        self.assertEqual(job["path"], CHROME)
        self.assertEqual(job["bin"], "google-chrome-stable")
        self.assertEqual(job["args"], ELECTRON)
        self.assertIsNone(job["fail_pattern"])
        self.assertEqual(job["locks"][0]["rev"], REV_B)
        chosen = decisions(
            head={CHROME: chrome_spec()},
            base={CHROME: None},
            gui_differs={CHROME: True},
            base_files={},
            head_files={},
            helper_differs=False,
            base_pins=both_pins(),
            head_pins=nixpkgs_at(REV_B, NAR_B),
        )
        chrome = next(item for item in chosen if item["app"]["name"] == "chrome")
        self.assertTrue(chrome["base_from_head"])

    def test_the_same_version_on_a_new_pin_does_not_launch(self) -> None:
        lines, jobs = report_for(
            {CHROME: chrome_spec(), DISCORD: discord_spec()},
            {CHROME: chrome_spec(), DISCORD: discord_spec()},
            gui_differs={CHROME: False, DISCORD: False},
            head_pins=nixpkgs_at(REV_B, NAR_B),
            versions={"chrome": ("1", "1"), "chrome-macos": ("1", "1")},
        )
        self.assertEqual(jobs, ())
        self.assertIn("chrome: 1", lines)
        self.assertIn("discord: unchanged", lines)

    def test_a_compare_target_does_not_launch(self) -> None:
        lines, jobs = report_for(
            {CHROME: chrome_spec()},
            {CHROME: chrome_spec()},
            gui_differs={CHROME: False},
            head_pins=nixpkgs_at(REV_B, NAR_B),
            versions={"chrome": ("1", "1"), "chrome-macos": ("1", "2")},
        )
        self.assertEqual(jobs, ())
        self.assertIn("chrome-macos: 1 -> 2", lines)

    def test_a_darwin_archive_version_change_launches(self) -> None:
        path = "home-manager/common/apps/alt-tab/gui.nix"
        spec = make_spec(path, (), (), (archive(DARWIN, "AltTab.app"),))
        lines, jobs = report_for(
            {path: spec},
            {path: spec},
            gui_differs={path: True},
            versions={"alt-tab": ("11.11.0", "11.12.0")},
        )
        self.assertEqual([job["name"] for job in jobs], ["alt-tab"])
        job = jobs[0]
        self.assertEqual(job["system"], DARWIN)
        self.assertEqual(job["os"], "macos-latest")
        self.assertEqual(job["app"], "AltTab.app")
        self.assertEqual(job["format"], "zip")
        self.assertEqual(job["url"], "https://example.com/AltTab.zip")
        self.assertIsNone(job["bin"])
        self.assertEqual(job["locks"], ())
        self.assertIn("alt-tab: 11.11.0 -> 11.12.0", lines)

    def test_a_darwin_package_version_change_launches_beside_linux(self) -> None:
        spec = make_spec(
            CHROME,
            ("nixpkgs",),
            (),
            (
                launch(LINUX, "google-chrome-stable", ELECTRON),
                make_app_target(DARWIN, "Google Chrome.app", (), None),
            ),
        )
        _, jobs = report_for(
            {CHROME: spec},
            {CHROME: spec},
            gui_differs={CHROME: False},
            head_pins=nixpkgs_at(REV_B, NAR_B),
            versions={"chrome": ("1", "1"), "chrome-macos": ("1", "2")},
        )
        self.assertEqual([job["name"] for job in jobs], ["chrome-macos"])
        self.assertEqual(jobs[0]["os"], "macos-latest")
        self.assertEqual(jobs[0]["app"], "Google Chrome.app")
        self.assertIsNone(jobs[0]["format"])
        self.assertEqual(jobs[0]["locks"][0]["rev"], REV_B)

    def test_discord_uses_its_own_lock_and_fail_pattern(self) -> None:
        head_pins = both_pins()
        head_pins["nixpkgs-discord"] = pin(REV_B, NAR_B)
        lines, jobs = report_for(
            {CHROME: chrome_spec(), DISCORD: discord_spec()},
            {CHROME: chrome_spec(), DISCORD: discord_spec()},
            gui_differs={CHROME: False, DISCORD: False},
            head_pins=head_pins,
            versions={"discord": ("1.0.171", "1.0.172"), "discord-macos": ("0.0.424", "0.0.424")},
        )
        self.assertEqual([job["name"] for job in jobs], ["discord"])
        self.assertEqual(jobs[0]["fail_pattern"], "fatal: Error:")
        self.assertEqual(jobs[0]["locks"][0]["name"], "nixpkgs-discord")
        self.assertIn("chrome: unchanged", lines)

    def test_a_missing_eval_version_raises(self) -> None:
        with self.assertRaises(ValueError):
            report_for(
                {CHROME: chrome_spec()},
                {CHROME: chrome_spec()},
                gui_differs={CHROME: False},
                head_pins=nixpkgs_at(REV_B, NAR_B),
            )

    def test_asyar_launches_from_the_head_nixpkgs_pin(self) -> None:
        _, jobs = report_for(
            {ASYAR: asyar_spec()},
            {ASYAR: asyar_spec()},
            gui_differs={ASYAR: False},
            base_files={MANIFEST: "1", PACKAGE: "same"},
            head_files={MANIFEST: "2", PACKAGE: "same"},
            base_pins=both_pins(REV_B, NAR_B),
            head_pins=both_pins(REV_B, NAR_B),
            versions={"asyar": ("0.1.2", "0.1.3"), "asyar-macos": ("0.1.2", "0.1.3")},
        )
        self.assertEqual([job["name"] for job in jobs], ["asyar"])
        job = jobs[0]
        self.assertEqual(job["path"], ASYAR)
        self.assertEqual(job["locks"][0]["rev"], REV_B)
        self.assertEqual(job["bin"], "asyar")
        self.assertEqual(job["args"], ())

    def test_a_changed_expression_uses_each_sides_tree(self) -> None:
        chosen = decisions(
            head={CHROME: chrome_spec()},
            base={CHROME: chrome_spec()},
            gui_differs={CHROME: True},
            base_files={},
            head_files={},
            helper_differs=False,
            base_pins=both_pins(),
            head_pins=both_pins(),
        )
        chrome = next(item for item in chosen if item["app"]["name"] == "chrome")
        self.assertEqual(chrome["action"], "eval")
        self.assertFalse(chrome["base_from_head"])

    def test_a_missing_base_target_raises(self) -> None:
        base = make_spec(CHROME, ("nixpkgs",), (), (compare(DARWIN),))
        with self.assertRaises(ValueError):
            report_for(
                {CHROME: chrome_spec()},
                {CHROME: base},
                gui_differs={CHROME: True},
                versions={"chrome-macos": ("1", "1")},
            )


class JobJsonTest(unittest.TestCase):
    def test_round_trip(self) -> None:
        job = _job(
            "vscode",
            "home-manager/common/apps/editor/vscode/gui.nix",
            "code",
            (*ELECTRON, "--wait"),
            None,
            "nixpkgs",
        )
        self.assertEqual(job_from_json(job_json(job)), job)

    def test_rejects_unknown_keys_a_non_linux_system_and_an_empty_pattern(self) -> None:
        job = _job(
            "emacs", "home-manager/common/apps/editor/emacs/gui.nix", "emacs", (), None, "nixpkgs"
        )
        body = job_json(job)
        body["extra"] = 1
        with self.assertRaises(ValueError):
            job_from_json(body)
        body.pop("extra")
        body["system"] = DARWIN
        with self.assertRaises(ValueError):
            job_from_json(body)
        body["system"] = LINUX
        body["failPattern"] = ""
        with self.assertRaises(ValueError):
            job_from_json(body)


class RepoFilesTest(unittest.TestCase):
    def test_gui_files_cover_the_apps(self) -> None:
        found = {
            path.relative_to(ROOT).as_posix()
            for path in (ROOT / "home-manager/common/apps").rglob("gui.nix")
        }
        self.assertEqual(found, LITERALS | set(BINS) | {PASSWORD})
        self.assertNotIn("home-manager/common/apps/raycast/gui.nix", found)
        for path, bin_name in BINS.items():
            text = (ROOT / path).read_text(encoding="utf-8")
            self.assertIn(f'bin = "{bin_name}"', text)
        password = (ROOT / PASSWORD).read_text(encoding="utf-8")
        self.assertNotIn("bin =", password)
        self.assertNotIn("version", password)
        exempt = {
            "home-manager/common/apps/obs/gui.nix",
            "home-manager/common/apps/spotify/gui.nix",
        }
        for path in found - exempt:
            text = (ROOT / path).read_text(encoding="utf-8")
            self.assertIn('app = "', text)
        rancher = (ROOT / "home-manager/common/apps/rancher-desktop/default.nix").read_text(
            encoding="utf-8"
        )
        self.assertIn("version = 19", rancher)
        self.assertNotIn(
            "version = 19",
            (ROOT / "home-manager/common/apps/rancher-desktop/gui.nix").read_text(encoding="utf-8"),
        )

    def test_flake_outputs_do_not_name_gui_apps(self) -> None:
        text = (ROOT / "flake.nix").read_text(encoding="utf-8")
        outputs = text.split("outputs =", 1)[1]
        for word in ("discord", "google-chrome", "obs-studio", "spotify", "emacs", "asyar"):
            self.assertNotIn(word, outputs)
        self.assertNotIn("packages", outputs.split("devShells", 1)[0])
        self.assertIn("nixpkgs-discord", text.split("outputs =", 1)[0])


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


def _lock(name: str, rev: str = REV_A, nar_hash: str = NAR_A) -> Lock:
    return make_lock(name, "NixOS", "nixpkgs", rev, nar_hash)


def _job(
    name: str,
    path: str,
    bin_name: str,
    args: tuple[str, ...],
    fail: str | None,
    lock: str,
    rev: str = REV_A,
    nar_hash: str = NAR_A,
) -> Job:
    return make_job(
        name,
        path,
        LINUX,
        bin_name,
        args,
        fail,
        (_lock(lock, rev, nar_hash),),
        None,
        None,
        None,
        None,
    )


def archive(system: str, app: str) -> Target:
    return make_archive_target(
        system,
        app,
        "zip",
        "https://example.com/AltTab.zip",
        "ab" * 32,
        (),
        None,
    )


if __name__ == "__main__":
    unittest.main()
