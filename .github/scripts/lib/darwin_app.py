import plistlib
import shutil
import subprocess
from pathlib import Path

from lib.gui_apps import nix_string


def fetchurl_expr(url: str, sha256: str) -> str:
    return (
        f"builtins.fetchurl {{\n  url = {nix_string(url)};\n  sha256 = {nix_string(sha256)};\n}}\n"
    )


def bundle_executable(app_path: Path) -> Path:
    plist_path = app_path / "Contents" / "Info.plist"
    if not plist_path.is_file():
        raise RuntimeError(f"missing {plist_path}")
    with plist_path.open("rb") as handle:
        info = plistlib.load(handle)
    if not isinstance(info, dict):
        raise RuntimeError(f"{plist_path} is not a dictionary")
    name = info.get("CFBundleExecutable")
    if not isinstance(name, str) or name == "":
        raise RuntimeError(f"{plist_path} CFBundleExecutable is missing")
    executable = app_path / "Contents" / "MacOS" / name
    if not executable.is_file():
        raise RuntimeError(f"missing {executable}")
    return executable


def extract_app(archive: Path, archive_format: str, app: str, dest: Path) -> Path:
    if archive_format not in {"zip", "dmg", "pkg"}:
        raise RuntimeError(f"unknown format {archive_format}")
    dest.mkdir()
    if archive_format == "zip":
        _run(["unzip", "-q", str(archive), "-d", str(dest)])
        found = dest / app
        if not found.is_dir():
            raise RuntimeError(f"missing {found}")
        return found
    if archive_format == "dmg":
        return _from_dmg(archive, app, dest, False)
    return _from_dmg(archive, app, dest, True)


def stage_bundle(source: Path, dest_root: Path) -> Path:
    dest_root.mkdir()
    dest = dest_root / source.name
    shutil.copytree(source, dest, symlinks=True)
    _run(["chmod", "-R", "u+w", str(dest)])
    _run(["xattr", "-dr", "com.apple.quarantine", str(dest)])
    return dest


def _from_dmg(archive: Path, app: str, dest: Path, pkg: bool) -> Path:
    mnt = dest / "mnt"
    mnt.mkdir()
    _run(["hdiutil", "attach", str(archive), "-mountpoint", str(mnt), "-nobrowse", "-quiet"])
    staged: Path | None = None
    body_error: RuntimeError | None = None
    try:
        if pkg:
            package = _one(_files_within(mnt, "*.pkg", 2), "pkg")
            expanded = dest / "expanded"
            expanded.mkdir()
            _run(["pkgutil", "--expand-full", str(package), str(expanded / "pkg")])
            found = _one([path for path in expanded.rglob(app) if path.is_dir()], app)
        else:
            found = mnt / app
            if not found.is_dir():
                raise RuntimeError(f"missing {found}")
        staged = dest / app
        shutil.copytree(found, staged, symlinks=True)
    except RuntimeError as caught:
        body_error = caught
    detach = subprocess.run(
        ["hdiutil", "detach", str(mnt), "-quiet"],
        check=False,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if body_error is not None:
        raise body_error
    if detach.returncode != 0:
        detail = detach.stderr.strip() or detach.stdout.strip()
        raise RuntimeError(f"hdiutil failed with exit {detach.returncode}: {detail}")
    if staged is None:
        raise RuntimeError(f"missing {app}")
    return staged


def _files_within(root: Path, pattern: str, max_depth: int) -> list[Path]:
    return [
        path
        for path in root.rglob(pattern)
        if path.is_file() and len(path.relative_to(root).parts) <= max_depth
    ]


def _one(paths: list[Path], label: str) -> Path:
    if len(paths) != 1:
        found = [str(path) for path in paths]
        raise RuntimeError(f"expected one {label}, found {found}")
    return paths[0]


def _run(command: list[str]) -> None:
    result = subprocess.run(command, check=False, capture_output=True, text=True, encoding="utf-8")
    if result.returncode != 0:
        detail = result.stderr.strip() or result.stdout.strip()
        raise RuntimeError(f"{command[0]} failed with exit {result.returncode}: {detail}")
