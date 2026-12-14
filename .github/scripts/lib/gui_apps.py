import json
import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path
from typing import Any
from urllib.parse import quote

REV = re.compile(r"^[0-9a-f]{40}$")
NAR = re.compile(r"^sha256-[A-Za-z0-9+/]+={0,2}$")
GITHUB_NAME = re.compile(r"^[A-Za-z0-9_.-]+$")
NIX_VERSION = re.compile(r'(?m)^[ \t]*version[ \t]*=[ \t]*"([^"]*)"[ \t]*;[ \t]*$')
JSON_VERSION = re.compile(r'"version"[ \t]*:[ \t]*"([^"]*)"')
LOCKS = ("nixpkgs", "nixpkgs-discord")
LINUX = "x86_64-linux"
DARWIN = "aarch64-darwin"
_SYSTEM_ATTR = {LINUX: "linux", DARWIN: "darwin"}
ELECTRON = ("--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage")
_JOB_KEYS = {
    "name",
    "owner",
    "repo",
    "rev",
    "narHash",
    "system",
    "bin",
    "args",
    "failPattern",
    "attr",
    "package",
}


@dataclass(frozen=True)
class Pin:
    owner: str
    repo: str
    rev: str
    nar_hash: str

    def __post_init__(self) -> None:
        _github_name(self.owner, "owner")
        _github_name(self.repo, "repo")
        _rev(self.rev)
        _nar(self.nar_hash)


@dataclass(frozen=True)
class Launch:
    bin: str
    args: tuple[str, ...]
    fail_pattern: str


@dataclass(frozen=True)
class FileApp:
    name: str
    path: str
    kind: str
    lock: str | None
    package: str | None
    launch: Launch | None


@dataclass(frozen=True)
class NixApp:
    name: str
    lock: str
    system: str
    attr: str
    launch: Launch | None


@dataclass(frozen=True)
class LaunchJob:
    name: str
    owner: str
    repo: str
    rev: str
    nar_hash: str
    system: str
    attr: str | None
    package: str | None
    bin: str
    args: tuple[str, ...]
    fail_pattern: str

    def __post_init__(self) -> None:
        if self.name == "" or self.bin == "":
            raise ValueError("launch job name and bin must be non-empty")
        _github_name(self.owner, "owner")
        _github_name(self.repo, "repo")
        _rev(self.rev)
        _nar(self.nar_hash)
        if self.system != LINUX:
            raise ValueError(f"{self.name} system is {self.system}")
        if (self.attr is None) == (self.package is None):
            raise ValueError(f"{self.name} needs exactly one of attr or package")
        if self.attr == "" or self.package == "":
            raise ValueError(f"{self.name} has an empty attr or package")

    def to_json(self) -> dict[str, object]:
        body: dict[str, object] = {
            "name": self.name,
            "owner": self.owner,
            "repo": self.repo,
            "rev": self.rev,
            "narHash": self.nar_hash,
            "system": self.system,
            "bin": self.bin,
            "args": list(self.args),
            "failPattern": self.fail_pattern,
        }
        if self.attr is not None:
            body["attr"] = self.attr
        if self.package is not None:
            body["package"] = self.package
        return body


@dataclass(frozen=True)
class Report:
    lines: tuple[str, ...]
    launches: tuple[LaunchJob, ...]


FILE_APPS = (
    FileApp("alt-tab", "home-manager/common/apps/alt-tab/default.nix", "nix", None, None, None),
    FileApp("dbeaver", "home-manager/common/apps/dbeaver/default.nix", "nix", None, None, None),
    FileApp(
        "hammerspoon", "home-manager/common/apps/hammerspoon/default.nix", "nix", None, None, None
    ),
    FileApp("karabiner", "home-manager/common/apps/karabiner/default.nix", "nix", None, None, None),
    FileApp("macskk", "home-manager/common/apps/macskk/default.nix", "nix", None, None, None),
    FileApp("mos", "home-manager/common/apps/mos/default.nix", "nix", None, None, None),
    FileApp(
        "rancher-desktop",
        "home-manager/common/apps/rancher-desktop/default.nix",
        "nix",
        None,
        None,
        None,
    ),
    FileApp("shottr", "home-manager/common/apps/shottr/default.nix", "nix", None, None, None),
    FileApp(
        "discord-macos", "home-manager/common/apps/discord/default.nix", "nix", None, None, None
    ),
    FileApp(
        "espanso-macos", "home-manager/common/apps/espanso/default.nix", "nix", None, None, None
    ),
    FileApp(
        "asyar",
        "home-manager/common/apps/asyar/manifest.json",
        "json",
        "nixpkgs",
        "home-manager/common/apps/asyar/package.nix",
        Launch("asyar", (), ""),
    ),
)

NIX_APPS = (
    NixApp(
        "chrome", "nixpkgs", LINUX, "google-chrome", Launch("google-chrome-stable", ELECTRON, "")
    ),
    NixApp(
        "discord", "nixpkgs-discord", LINUX, "discord", Launch("discord", ELECTRON, "fatal: Error:")
    ),
    NixApp("emacs", "nixpkgs", LINUX, "emacs-pgtk", Launch("emacs", (), "")),
    NixApp("vscode", "nixpkgs", LINUX, "vscode", Launch("code", (*ELECTRON, "--wait"), "")),
    NixApp("espanso", "nixpkgs", LINUX, "espanso", Launch("espanso", ("daemon",), "")),
    NixApp("obs", "nixpkgs", LINUX, "obs-studio", Launch("obs", (), "")),
    NixApp("spotify", "nixpkgs", LINUX, "spotify", Launch("spotify", ELECTRON, "")),
    NixApp(
        "wezterm",
        "nixpkgs",
        LINUX,
        "wezterm",
        Launch("wezterm", ("start", "--always-new-process"), ""),
    ),
    NixApp("chrome-macos", "nixpkgs", DARWIN, "google-chrome", None),
    NixApp("emacs-macos", "nixpkgs", DARWIN, "emacs-macport", None),
    NixApp("1password", "nixpkgs", DARWIN, "_1password-gui", None),
)


def _check_catalog() -> None:
    names = [file_app.name for file_app in FILE_APPS] + [nix_app.name for nix_app in NIX_APPS]
    if len(names) != len(set(names)):
        raise RuntimeError(f"duplicate app names: {names}")
    for file_app in FILE_APPS:
        launches = file_app.launch is not None
        if launches != (file_app.package is not None) or launches != (file_app.lock is not None):
            raise RuntimeError(f"{file_app.name} launch fields disagree")
        if file_app.lock is not None and file_app.lock not in LOCKS:
            raise RuntimeError(f"{file_app.name} lock is {file_app.lock}")
    for nix_app in NIX_APPS:
        if nix_app.lock not in LOCKS:
            raise RuntimeError(f"{nix_app.name} lock is {nix_app.lock}")
        if nix_app.system not in _SYSTEM_ATTR:
            raise RuntimeError(f"{nix_app.name} system is {nix_app.system}")
        if nix_app.launch is not None and nix_app.system != LINUX:
            raise RuntimeError(f"{nix_app.name} launches on {nix_app.system}")


_check_catalog()


def _rev(rev: str) -> None:
    if REV.fullmatch(rev) is None:
        raise ValueError(f"rev is not 40 hex characters: {rev}")


def _nar(nar_hash: str) -> None:
    if NAR.fullmatch(nar_hash) is None:
        raise ValueError(f"narHash is not a sha256 SRI: {nar_hash}")


def _github_name(value: str, label: str) -> None:
    if GITHUB_NAME.fullmatch(value) is None:
        raise ValueError(f"{label} is not a GitHub name: {value}")


def file_version(text: str, kind: str) -> str:
    found: list[str]
    if kind == "nix":
        found = NIX_VERSION.findall(text)
    elif kind == "json":
        found = JSON_VERSION.findall(text)
    else:
        raise ValueError(f"unknown version kind {kind}")
    if len(found) != 1 or found[0] == "":
        raise ValueError(f"expected one version, found {found!r}")
    return found[0]


def parse_pin(text: str, node: str) -> Pin:
    parsed: Any = json.loads(text)
    if not isinstance(parsed, dict):
        raise ValueError("flake.lock is not an object")
    nodes = parsed.get("nodes")
    if not isinstance(nodes, dict):
        raise ValueError("flake.lock has no nodes object")
    entry = nodes.get(node)
    if not isinstance(entry, dict):
        raise ValueError(f"flake.lock has no node {node}")
    locked = entry.get("locked")
    if not isinstance(locked, dict):
        raise ValueError(f"flake.lock node {node} has no locked object")
    if locked.get("type") != "github":
        raise ValueError(f"flake.lock node {node} type is {locked.get('type')!r}")
    owner = locked.get("owner")
    repo = locked.get("repo")
    rev = locked.get("rev")
    nar_hash = locked.get("narHash")
    if not isinstance(owner, str) or not isinstance(repo, str):
        raise ValueError(f"flake.lock node {node} is missing owner or repo")
    if not isinstance(rev, str) or not isinstance(nar_hash, str):
        raise ValueError(f"flake.lock node {node} is missing rev or narHash")
    return Pin(owner, repo, rev, nar_hash)


def pins_differ(base: Mapping[str, Pin], head: Mapping[str, Pin]) -> bool:
    for name in LOCKS:
        if name not in base or name not in head:
            raise ValueError(f"missing pin {name}")
        if base[name] != head[name]:
            return True
    return False


def flake_url(pin: Pin) -> str:
    return f"github:{pin.owner}/{pin.repo}/{pin.rev}?narHash={quote(pin.nar_hash, safe='')}"


def nix_string(value: str) -> str:
    if "\n" in value or "${" in value or "\x00" in value:
        raise ValueError(f"cannot embed {value!r} in a Nix string")
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def versions_expr(pin: Pin, apps: tuple[NixApp, ...]) -> str:
    if not apps:
        raise ValueError("versions_expr needs at least one app")
    systems: list[str] = []
    for app in apps:
        if app.system not in systems:
            systems.append(app.system)
    bindings = "\n".join(_system_binding(system) for system in systems)
    fields = "\n".join(
        f"  {nix_string(app.name)} = {_system_attr(app.system)}.{nix_string(app.attr)}.version;"
        for app in apps
    )
    return (
        "let\n"
        f"  flake = builtins.getFlake {nix_string(flake_url(pin))};\n"
        f"{bindings}\n"
        "in\n"
        "{\n"
        f"{fields}\n"
        "}\n"
    )


def _system_attr(system: str) -> str:
    attr = _SYSTEM_ATTR.get(system)
    if attr is None:
        raise ValueError(f"unsupported system {system}")
    return attr


def _system_binding(system: str) -> str:
    attr = _system_attr(system)
    return (
        f"  {attr} = import flake.outPath {{\n"
        f"    system = {nix_string(system)};\n"
        "    config.allowUnfree = true;\n"
        "  };"
    )


def _package_path(root: Path, relative: str) -> Path:
    parts = Path(relative).parts
    if relative.startswith("/") or ".." in parts:
        raise ValueError(f"package path must stay in the repo: {relative}")
    path = (root / relative).resolve()
    root_resolved = root.resolve()
    if path != root_resolved and root_resolved not in path.parents:
        raise ValueError(f"package path must stay in the repo: {relative}")
    if not path.is_file():
        raise ValueError(f"missing {path}")
    return path


def nix_path(path: Path) -> str:
    text = path.as_posix()
    if not text.startswith("/") or '"' in text or "${" in text or "\n" in text:
        raise ValueError(f"cannot embed path {text}")
    return f"/. + {nix_string(text)}"


def build_expr(job: LaunchJob, root: Path) -> str:
    pin = Pin(job.owner, job.repo, job.rev, job.nar_hash)
    if job.package is not None:
        body = f"pkgs.callPackage ({nix_path(_package_path(root, job.package))}) {{ }}"
    elif job.attr is not None:
        body = f"pkgs.{nix_string(job.attr)}"
    else:
        raise ValueError(f"{job.name} needs exactly one of attr or package")
    return (
        "let\n"
        f"  flake = builtins.getFlake {nix_string(flake_url(pin))};\n"
        "  pkgs = import flake.outPath {\n"
        f"    system = {nix_string(job.system)};\n"
        "    config.allowUnfree = true;\n"
        "  };\n"
        "in\n"
        f"{body}\n"
    )


def apps_for_lock(lock: str) -> tuple[NixApp, ...]:
    if lock not in LOCKS:
        raise ValueError(f"unknown lock {lock}")
    return tuple(app for app in NIX_APPS if app.lock == lock)


def _launch_job(
    name: str, pin: Pin, launch: Launch, attr: str | None, package: str | None
) -> LaunchJob:
    return LaunchJob(
        name,
        pin.owner,
        pin.repo,
        pin.rev,
        pin.nar_hash,
        LINUX,
        attr,
        package,
        launch.bin,
        launch.args,
        launch.fail_pattern,
    )


def changed_launches(
    *,
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
    nix_versions: Mapping[str, tuple[str, str]],
) -> Report:
    for name in LOCKS:
        if name not in base_pins or name not in head_pins:
            raise ValueError(f"missing pin {name}")
    lines: list[str] = []
    launches: list[LaunchJob] = []
    for file_app in FILE_APPS:
        if file_app.name not in head_files:
            raise ValueError(f"missing head file for {file_app.name}")
        if file_app.name not in base_files:
            raise ValueError(f"missing base file for {file_app.name}")
        head_version = file_version(head_files[file_app.name], file_app.kind)
        base_text = base_files[file_app.name]
        base_version = None if base_text is None else file_version(base_text, file_app.kind)
        if base_version == head_version:
            lines.append(f"{file_app.name}: {head_version}")
            continue
        shown = base_version if base_version is not None else "absent"
        lines.append(f"{file_app.name}: {shown} -> {head_version}")
        launch = file_app.launch
        lock = file_app.lock
        if launch is None or lock is None:
            continue
        launches.append(_launch_job(file_app.name, head_pins[lock], launch, None, file_app.package))
    for nix_app in NIX_APPS:
        if base_pins[nix_app.lock] == head_pins[nix_app.lock]:
            lines.append(f"{nix_app.name}: rev unchanged")
            continue
        versions = nix_versions.get(nix_app.name)
        if versions is None:
            raise ValueError(f"missing versions for {nix_app.name}")
        base_version, head_version = versions
        if base_version == "" or head_version == "":
            raise ValueError(f"empty version for {nix_app.name}")
        if base_version == head_version:
            lines.append(f"{nix_app.name}: {head_version}")
            continue
        lines.append(f"{nix_app.name}: {base_version} -> {head_version}")
        launch = nix_app.launch
        if launch is None:
            continue
        launches.append(
            _launch_job(nix_app.name, head_pins[nix_app.lock], launch, nix_app.attr, None)
        )
    return Report(tuple(lines), tuple(launches))


def _require_str(data: Mapping[str, Any], key: str, *, allow_empty: bool) -> str:
    value = data.get(key)
    if not isinstance(value, str) or (value == "" and not allow_empty):
        raise ValueError(f"APP_JOB {key} must be a string")
    return value


def job_from_json(data: Mapping[str, Any]) -> LaunchJob:
    unknown = set(data) - _JOB_KEYS
    if unknown:
        raise ValueError(f"APP_JOB has unknown keys: {sorted(unknown)}")
    args = data.get("args")
    if not isinstance(args, list) or not all(isinstance(item, str) for item in args):
        raise ValueError("APP_JOB args must be a list of strings")
    attr = data.get("attr")
    package = data.get("package")
    if attr is None and package is None:
        raise ValueError("APP_JOB needs attr or package")
    if not isinstance(attr, str) and attr is not None:
        raise ValueError("APP_JOB attr must be a string")
    if not isinstance(package, str) and package is not None:
        raise ValueError("APP_JOB package must be a string")
    return LaunchJob(
        _require_str(data, "name", allow_empty=False),
        _require_str(data, "owner", allow_empty=False),
        _require_str(data, "repo", allow_empty=False),
        _require_str(data, "rev", allow_empty=False),
        _require_str(data, "narHash", allow_empty=False),
        _require_str(data, "system", allow_empty=False),
        attr,
        package,
        _require_str(data, "bin", allow_empty=False),
        tuple(args),
        _require_str(data, "failPattern", allow_empty=True),
    )
