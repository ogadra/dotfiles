#!/usr/bin/env python3

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

from lib.app_start import start_app
from lib.gui_apps import (
    FILE_APPS,
    LOCKS,
    LaunchJob,
    Pin,
    apps_for_lock,
    build_expr,
    changed_launches,
    job_from_json,
    parse_pin,
    pins_differ,
    versions_expr,
)

SHA = re.compile(r"^[0-9a-f]{40}$")


def main(argv: list[str] | None = None) -> None:
    if argv is None:
        argv = sys.argv[1:]
    if argv == ["pins"]:
        pins_command()
        return
    if argv == ["compare"]:
        compare_command()
        return
    if argv == ["expr"]:
        sys.stdout.write(build_expr(job_from_env(), Path.cwd()))
        return
    if argv == ["run"]:
        run_command()
        return
    raise SystemExit("usage: gui_app_versions.py pins|compare|expr|run")


def pins_command() -> None:
    base, head = lock_texts()
    need = pins_differ(parse_pins(base), parse_pins(head))
    value = "true" if need else "false"
    github_output("need_nix", value)
    print(f"need_nix={value}")


def compare_command() -> None:
    sha = base_sha()
    head = head_sha()
    base_files = {app.name: read_git(sha, app.path) for app in FILE_APPS}
    head_files: dict[str, str] = {}
    for app in FILE_APPS:
        text = read_git(head, app.path)
        if text is None:
            raise RuntimeError(f"{app.path} is not in {head}")
        head_files[app.name] = text
    base_lock, head_lock = lock_texts()
    base_pins = parse_pins(base_lock)
    head_pins = parse_pins(head_lock)
    report = changed_launches(
        base_files=base_files,
        head_files=head_files,
        base_pins=base_pins,
        head_pins=head_pins,
        nix_versions=eval_changed(base_pins, head_pins),
    )
    for line in report.lines:
        print(line)
    github_output(
        "matrix",
        json.dumps([job.to_json() for job in report.launches], separators=(",", ":")),
    )


def run_command() -> None:
    job = job_from_env()
    seconds = required_seconds()
    out = nix_build(build_expr(job, Path.cwd()))
    binary = Path(out) / "bin" / job.bin
    if not binary.is_file():
        raise RuntimeError(f"missing {binary}")
    home = Path(tempfile.mkdtemp(prefix="app-start-home-"))
    runtime = Path(tempfile.mkdtemp(prefix="app-start-runtime-"))
    runtime.chmod(0o700)
    env = dict(os.environ)
    env["HOME"] = str(home)
    env["XDG_RUNTIME_DIR"] = str(runtime)
    env["LIBGL_ALWAYS_SOFTWARE"] = "1"
    env.pop("WAYLAND_DISPLAY", None)
    command = ["xvfb-run", "-a", "dbus-run-session", "--", str(binary), *job.args]
    pattern = None if job.fail_pattern == "" else job.fail_pattern
    print(" ".join(command))
    try:
        print(start_app(command, seconds, pattern, env))
    finally:
        shutil.rmtree(home)
        shutil.rmtree(runtime)


def job_from_env() -> LaunchJob:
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
    sha = base_sha()
    base = read_git(sha, "flake.lock")
    head = read_git(head_sha(), "flake.lock")
    if base is None or head is None:
        raise RuntimeError("flake.lock is missing")
    return base, head


def parse_pins(text: str) -> dict[str, Pin]:
    return {name: parse_pin(text, name) for name in LOCKS}


def eval_changed(
    base_pins: dict[str, Pin], head_pins: dict[str, Pin]
) -> dict[str, tuple[str, str]]:
    versions: dict[str, tuple[str, str]] = {}
    for lock in LOCKS:
        if base_pins[lock] == head_pins[lock]:
            continue
        apps = apps_for_lock(lock)
        base_versions = nix_eval(versions_expr(base_pins[lock], apps))
        head_versions = nix_eval(versions_expr(head_pins[lock], apps))
        for app in apps:
            if app.name not in base_versions or app.name not in head_versions:
                raise RuntimeError(f"nix eval missing {app.name}")
            versions[app.name] = (base_versions[app.name], head_versions[app.name])
    return versions


def nix_eval(expr: str) -> dict[str, str]:
    result = subprocess.run(
        ["nix", "eval", "--impure", "--json", "--expr", expr],
        check=False,
        stdout=subprocess.PIPE,
        text=True,
        encoding="utf-8",
    )
    if result.returncode != 0:
        raise RuntimeError(f"nix eval failed with exit {result.returncode}")
    parsed: Any = json.loads(result.stdout)
    if not isinstance(parsed, dict):
        raise RuntimeError("nix eval did not return an object")
    versions: dict[str, str] = {}
    for key, value in parsed.items():
        if not isinstance(key, str) or not isinstance(value, str) or value == "":
            raise RuntimeError(f"invalid version for {key!r}")
        versions[key] = value
    return versions


def nix_build(expr: str) -> str:
    result = subprocess.run(
        ["nix", "build", "--impure", "--no-link", "--print-out-paths", "--expr", expr],
        check=False,
        stdout=subprocess.PIPE,
        text=True,
        encoding="utf-8",
    )
    if result.returncode != 0:
        raise RuntimeError(f"nix build failed with exit {result.returncode}")
    lines = [line for line in result.stdout.splitlines() if line]
    if len(lines) != 1:
        raise RuntimeError(f"nix build returned {lines!r}")
    return lines[0]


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
        stdout=subprocess.PIPE,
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
