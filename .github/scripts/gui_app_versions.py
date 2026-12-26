#!/usr/bin/env python3

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from collections.abc import Callable
from pathlib import Path
from typing import Any

from lib.app_start import start_app
from lib.darwin_app import bundle_executable, extract_app, fetchurl_expr, stage_bundle
from lib.gui_apps import (
    DARWIN,
    GUI_PATH,
    LINUX,
    LOCKS,
    App,
    Choice,
    Job,
    Pin,
    Spec,
    build_expr,
    changed_launches,
    decisions,
    job_from_json,
    job_json,
    metadata_expr,
    parse_pin,
    parse_spec,
    versions_expr,
)

SHA = re.compile(r"^[0-9a-f]{40}$")
NETWORK_ERROR = re.compile(r"unable to download|curl error|networking issues")
HELPER = "lib/gui-app.nix"


def main(argv: list[str] | None = None) -> None:
    if argv is None:
        argv = sys.argv[1:]
    if argv == ["compare"]:
        compare_command()
        return
    if argv == ["expr"]:
        sys.stdout.write(build_expr(job_from_env(), Path.cwd()))
        return
    if argv == ["run"]:
        run_command()
        return
    raise SystemExit("usage: gui_app_versions.py compare|expr|run")


def compare_command() -> None:
    base = base_sha()
    head = head_sha()
    head_paths = git_paths(head)
    if not head_paths:
        raise RuntimeError("no gui.nix files")
    head_specs = _specs(Path.cwd(), head_paths)
    helper_base = read_git(base, HELPER)
    helper_head = read_git(head, HELPER)
    if helper_head is None:
        raise RuntimeError(f"{HELPER} is not in {head}")
    helper_differs = helper_base != helper_head
    base_specs: dict[str, Spec | None] = {}
    gui_differs: dict[str, bool] = {}
    need_base: list[str] = []
    for path in head_paths:
        base_text = read_git(base, path)
        head_text = read_git(head, path)
        if head_text is None:
            raise RuntimeError(f"{path} is not in {head}")
        if base_text is None:
            base_specs[path] = None
            gui_differs[path] = True
            continue
        differs = base_text != head_text
        gui_differs[path] = differs
        if differs or helper_differs:
            need_base.append(path)
        else:
            base_specs[path] = head_specs[path]
    if need_base:
        if helper_base is None:
            raise RuntimeError(f"base has gui.nix without {HELPER}")
        archive = materialize(base)
        try:
            base_parsed = _specs(archive, tuple(need_base))
        finally:
            shutil.rmtree(archive)
        for path in need_base:
            base_specs[path] = base_parsed[path]
    file_paths = _file_paths(head_specs, base_specs)
    base_files = {path: read_git(base, path) for path in file_paths}
    head_files: dict[str, str] = {}
    for path in file_paths:
        text = read_git(head, path)
        if text is None:
            raise RuntimeError(f"{path} is not in {head}")
        head_files[path] = text
    base_lock, head_lock = lock_texts()
    base_pins = parse_pins(base_lock)
    head_pins = parse_pins(head_lock)
    chosen = decisions(
        head=head_specs,
        base=base_specs,
        gui_differs=gui_differs,
        base_files=base_files,
        head_files=head_files,
        helper_differs=helper_differs,
        base_pins=base_pins,
        head_pins=head_pins,
    )
    lines, launches = changed_launches(
        head=head_specs,
        base=base_specs,
        gui_differs=gui_differs,
        base_files=base_files,
        head_files=head_files,
        helper_differs=helper_differs,
        base_pins=base_pins,
        head_pins=head_pins,
        versions=eval_versions(chosen, base_pins, head_pins),
    )
    for line in lines:
        print(line)
    github_output("matrix", json.dumps([job_json(job) for job in launches], separators=(",", ":")))


def _app_tempdir(prefix: str) -> Path:
    return Path(tempfile.mkdtemp(prefix=prefix, dir="/tmp"))


def run_command() -> None:
    job = job_from_env()
    seconds = required_seconds()
    home = _app_tempdir("app-start-home-")
    runtime = _app_tempdir("app-start-runtime-")
    runtime.chmod(0o700)
    work = _app_tempdir("app-start-work-")
    env = dict(os.environ)
    env["HOME"] = str(home)
    env["XDG_RUNTIME_DIR"] = str(runtime)
    try:
        command = launch_command(job, work, env)
        print(" ".join(command))
        print(start_app(command, seconds, job["fail_pattern"], env))
    finally:
        shutil.rmtree(home)
        shutil.rmtree(runtime)
        shutil.rmtree(work)


_GLIBC_SONAMES = {
    "libc.so.6",
    "libm.so.6",
    "libgcc_s.so.1",
    "libdl.so.2",
    "libpthread.so.0",
    "librt.so.1",
    "ld-linux-x86-64.so.2",
}


def _needed_sonames(path: Path) -> list[str]:
    result = subprocess.run(
        ["readelf", "-d", str(path)],
        check=True,
        capture_output=True,
        text=True,
    )
    names: list[str] = []
    for line in result.stdout.splitlines():
        if "(NEEDED)" not in line:
            continue
        start = line.find("[")
        end = line.rfind("]")
        names.append(line[start + 1 : end])
    return names


def stage_mesa_vendor(work: Path, source: Path) -> Path:
    egl = (source / "libEGL_mesa.so.0").resolve()
    if not egl.is_file():
        raise RuntimeError(f"missing {source / 'libEGL_mesa.so.0'}")
    dest = work / "mesa-libs"
    dest.mkdir()
    pending = [("libEGL_mesa.so.0", egl)]
    copied: list[Path] = []
    seen: set[str] = set()
    while pending:
        soname, current = pending.pop()
        if soname in seen:
            continue
        seen.add(soname)
        target = dest / soname
        shutil.copy2(current, target)
        copied.append(target)
        for needed in _needed_sonames(current):
            if needed in _GLIBC_SONAMES or needed in seen:
                continue
            library = (source / needed).resolve()
            if not library.is_file():
                raise RuntimeError(f"missing {source / needed}")
            pending.append((needed, library))
    rpath = f"{dest}:{source}"
    for library in copied:
        subprocess.run(["patchelf", "--set-rpath", rpath, str(library)], check=True)
    vendor = work / "egl-vendor.json"
    vendor.write_text(
        '{"file_format_version":"1.0.0","ICD":'
        f'{{"library_path":"{dest / "libEGL_mesa.so.0"}"}}}}\n',
        encoding="utf-8",
    )
    return vendor


def isolate_fontconfig(home: Path, source: Path) -> str:
    if not source.is_dir():
        raise RuntimeError(f"missing {source}")
    fonts = home / "fonts"
    shutil.copytree(source, fonts)
    cache = home / ".cache" / "fontconfig"
    cache.mkdir(parents=True)
    conf = home / "fonts.conf"
    conf.write_text(
        "<?xml version='1.0'?>\n"
        "<fontconfig>\n"
        f"  <dir>{fonts}</dir>\n"
        f"  <cachedir>{cache}</cachedir>\n"
        "</fontconfig>\n",
        encoding="utf-8",
    )
    return str(conf)


def launch_command(job: Job, work: Path, env: dict[str, str]) -> list[str]:
    if job["system"] == LINUX:
        if job["bin"] is None:
            raise RuntimeError(f"{job['name']} has no bin")
        env["LIBGL_ALWAYS_SOFTWARE"] = "1"
        env["XDG_SESSION_TYPE"] = "x11"
        env["GDK_BACKEND"] = "x11"
        env["ELECTRON_OZONE_PLATFORM_HINT"] = "x11"
        env["FONTCONFIG_FILE"] = isolate_fontconfig(
            Path(env["HOME"]), Path("/usr/share/fonts/truetype/liberation")
        )
        env.pop("WAYLAND_DISPLAY", None)
        if job["name"] == "wezterm":
            env["WEZTERM_LOG"] = "debug"
            env["GALLIUM_DRIVER"] = "llvmpipe"
            env["LIBGL_DRIVERS_PATH"] = "/usr/lib/x86_64-linux-gnu/dri"
            vendor = stage_mesa_vendor(work, Path("/usr/lib/x86_64-linux-gnu"))
            env["__EGL_VENDOR_LIBRARY_FILENAMES"] = str(vendor)
        out = nix_build(build_expr(job, Path.cwd()))
        binary = Path(out) / "bin" / job["bin"]
        if not binary.is_file():
            raise RuntimeError(f"missing {binary}")
        return ["xvfb-run", "-a", "dbus-run-session", "--", str(binary), *job["args"]]
    if job["system"] != DARWIN:
        raise RuntimeError(f"unsupported system {job['system']}")
    if job["app"] is None:
        raise RuntimeError(f"{job['name']} has no app")
    source = darwin_bundle(job, work)
    staged = stage_bundle(source, work / "stage")
    return [str(bundle_executable(staged)), *job["args"]]


def darwin_bundle(job: Job, work: Path) -> Path:
    if job["app"] is None:
        raise RuntimeError(f"{job['name']} has no app")
    if job["format"] is None:
        if job["url"] is not None or job["sha256"] is not None:
            raise RuntimeError(f"{job['name']} archive fields are incomplete")
        out = nix_build(build_expr(job, Path.cwd()))
        bundle = Path(out) / "Applications" / job["app"]
        if not bundle.is_dir():
            raise RuntimeError(f"missing {bundle}")
        return bundle
    if job["url"] is None or job["sha256"] is None:
        raise RuntimeError(f"{job['name']} archive fields are incomplete")
    archive = Path(nix_build(fetchurl_expr(job["url"], job["sha256"])))
    return extract_app(archive, job["format"], job["app"], work / "extract")


def eval_versions(
    chosen: tuple[Choice, ...],
    base_pins: dict[str, Pin],
    head_pins: dict[str, Pin],
) -> dict[str, tuple[str, str]]:
    head_targets = [item["app"] for item in chosen if item["action"] == "eval"]
    base_on_head = [
        item["app"] for item in chosen if item["action"] == "eval" and item["base_from_head"]
    ]
    base_on_base = [
        item["app"] for item in chosen if item["action"] == "eval" and not item["base_from_head"]
    ]
    head_versions = eval_tree(Path.cwd(), head_targets, head_pins)
    base_versions = eval_tree(Path.cwd(), base_on_head, base_pins)
    if base_on_base:
        archive = materialize(base_sha())
        try:
            from_base = eval_tree(archive, base_on_base, base_pins)
        finally:
            shutil.rmtree(archive)
        overlap = set(base_versions) & set(from_base)
        if overlap:
            raise RuntimeError(f"version eval repeated {sorted(overlap)}")
        base_versions.update(from_base)
    versions: dict[str, tuple[str, str]] = {}
    for target in head_targets:
        base_version = base_versions.get(target["name"])
        head_version = head_versions.get(target["name"])
        if base_version is None or head_version is None:
            raise RuntimeError(f"nix eval missing {target['name']}")
        versions[target["name"]] = (base_version, head_version)
    return versions


def eval_tree(root: Path, targets: list[App], pins: dict[str, Pin]) -> dict[str, str]:
    if not targets:
        return {}
    parsed = nix_json(versions_expr(root, tuple(targets), pins, Path.cwd()))
    if set(parsed) != {target["name"] for target in targets}:
        raise RuntimeError(f"version keys disagree: {sorted(parsed)}")
    versions: dict[str, str] = {}
    for name, value in parsed.items():
        if not isinstance(value, str) or value == "":
            raise RuntimeError(f"invalid version for {name!r}")
        versions[name] = value
    return versions


def job_from_env() -> Job:
    raw = os.environ.get("APP_JOB")
    if raw is None or raw == "":
        raise RuntimeError("APP_JOB is not set")
    parsed: Any = json.loads(raw)
    if not isinstance(parsed, dict):
        raise ValueError("APP_JOB is not an object")
    return job_from_json(parsed)


def required_seconds() -> float:
    raw = os.environ.get("APP_SECONDS")
    if raw is None or raw == "":
        raise RuntimeError("APP_SECONDS is not set")
    seconds = float(raw)
    if seconds <= 0:
        raise ValueError("APP_SECONDS must be positive")
    return seconds


def github_output(name: str, value: str) -> None:
    path = os.environ.get("GITHUB_OUTPUT")
    if path is None or path == "":
        raise RuntimeError("GITHUB_OUTPUT is not set")
    if "\n" in value or "\r" in value:
        raise RuntimeError(f"{name} contains a newline")
    with Path(path).open("a", encoding="utf-8") as handle:
        handle.write(f"{name}={value}\n")


def lock_texts() -> tuple[str, str]:
    base = read_git(base_sha(), "flake.lock")
    head = read_git(head_sha(), "flake.lock")
    if base is None or head is None:
        raise RuntimeError("flake.lock is missing")
    return base, head


def parse_pins(text: str) -> dict[str, Pin]:
    return {name: parse_pin(text, name) for name in LOCKS}


def git_paths(sha: str) -> tuple[str, ...]:
    result = subprocess.run(
        ["git", "ls-tree", "-r", "--name-only", sha],
        check=False,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if result.returncode != 0:
        raise RuntimeError(f"git ls-tree {sha} failed: {result.stderr.strip()}")
    return tuple(sorted(line for line in result.stdout.splitlines() if GUI_PATH.fullmatch(line)))


def _specs(root: Path, paths: tuple[str, ...]) -> dict[str, Spec]:
    parsed = nix_json(metadata_expr(root, paths))
    if set(parsed) != set(paths):
        raise RuntimeError("metadata keys disagree with gui.nix paths")
    return {path: parse_spec(path, parsed[path]) for path in paths}


def _file_paths(head_specs: dict[str, Spec], base_specs: dict[str, Spec | None]) -> tuple[str, ...]:
    found: set[str] = set()
    for spec in head_specs.values():
        found.update(spec["files"])
    for base_spec in base_specs.values():
        if base_spec is not None:
            found.update(base_spec["files"])
    return tuple(sorted(found))


def run_retry(
    command: list[str], sleep: Callable[[float], None]
) -> subprocess.CompletedProcess[str]:
    result: subprocess.CompletedProcess[str] | None = None
    for attempt in range(4):
        result = subprocess.run(
            command, check=False, capture_output=True, text=True, encoding="utf-8"
        )
        if result.returncode == 0:
            return result
        output = result.stderr + result.stdout
        if attempt == 3 or NETWORK_ERROR.search(output) is None:
            return result
        sleep(30 * 2**attempt)
    if result is None:
        raise RuntimeError("retry did not run")
    return result


def nix_json(expr: str) -> dict[str, Any]:
    result = run_retry(["nix", "eval", "--impure", "--json", "--expr", expr], time.sleep)
    if result.returncode != 0:
        raise RuntimeError(
            f"nix eval failed with exit {result.returncode}: {result.stderr.strip()}"
        )
    parsed: Any = json.loads(result.stdout)
    if not isinstance(parsed, dict):
        raise RuntimeError("nix eval did not return an object")
    body: dict[str, Any] = {}
    for key, value in parsed.items():
        if not isinstance(key, str):
            raise RuntimeError("nix eval returned a non-string key")
        body[key] = value
    return body


def nix_build(expr: str) -> str:
    result = run_retry(
        ["nix", "build", "--impure", "--no-link", "--print-out-paths", "--expr", expr],
        time.sleep,
    )
    if result.returncode != 0:
        raise RuntimeError(
            f"nix build failed with exit {result.returncode}: {result.stderr.strip()}"
        )
    lines = [line for line in result.stdout.splitlines() if line]
    if len(lines) != 1:
        raise RuntimeError(f"nix build returned {lines!r}")
    return lines[0]


def materialize(sha: str) -> Path:
    dest = Path(tempfile.mkdtemp(prefix="gui-app-"))
    archive = subprocess.run(["git", "archive", sha], check=False, stdout=subprocess.PIPE)
    if archive.returncode != 0:
        shutil.rmtree(dest)
        raise RuntimeError(f"git archive {sha} failed")
    extract = subprocess.run(["tar", "-x", "-C", str(dest)], check=False, input=archive.stdout)
    if extract.returncode != 0:
        shutil.rmtree(dest)
        raise RuntimeError(f"tar extract {sha} failed")
    return dest


def base_sha() -> str:
    sha = os.environ.get("BASE_SHA")
    if sha is None or sha == "":
        raise RuntimeError("BASE_SHA is not set")
    if SHA.fullmatch(sha) is None:
        raise ValueError(f"BASE_SHA is not a commit: {sha}")
    return sha


def head_sha() -> str:
    result = subprocess.run(
        ["git", "rev-parse", "HEAD"],
        check=False,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if result.returncode != 0:
        raise RuntimeError("git rev-parse HEAD failed")
    sha = result.stdout.strip()
    if SHA.fullmatch(sha) is None:
        raise RuntimeError(f"HEAD is not a commit: {sha}")
    return sha


def read_git(sha: str, path: str) -> str | None:
    result = subprocess.run(
        ["git", "show", f"{sha}:{path}"],
        check=False,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if result.returncode == 0:
        return result.stdout
    if result.returncode == 128 and _git_missing(result.stderr):
        return None
    raise RuntimeError(f"git show {sha}:{path} failed: {result.stderr.strip()}")


def _git_missing(stderr: str) -> bool:
    return "does not exist in" in stderr or "exists on disk, but not in" in stderr


if __name__ == "__main__":
    main()
