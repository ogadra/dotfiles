import json
import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Literal
from urllib.parse import quote

REV = re.compile(r"^[0-9a-f]{40}$")
NAR = re.compile(r"^sha256-[A-Za-z0-9+/]+={0,2}$")
GITHUB_NAME = re.compile(r"^[A-Za-z0-9_.-]+$")
PART = re.compile(r"^[A-Za-z0-9._-]+$")
GUI_PATH = re.compile(r"^home-manager/common/apps(?:/[A-Za-z0-9._-]+)+/gui\.nix$")
LOCKS = ("nixpkgs", "nixpkgs-discord")
LINUX = "x86_64-linux"
DARWIN = "aarch64-darwin"
SYSTEMS = (LINUX, DARWIN)
_JOB_KEYS = {"name", "path", "system", "bin", "args", "failPattern", "locks"}
_LOCK_KEYS = {"name", "owner", "repo", "rev", "narHash"}
Action = Literal["unchanged", "eval"]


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
class LockPin:
    name: str
    owner: str
    repo: str
    rev: str
    nar_hash: str

    def __post_init__(self) -> None:
        if self.name not in LOCKS:
            raise ValueError(f"unknown lock {self.name}")
        _github_name(self.owner, "owner")
        _github_name(self.repo, "repo")
        _rev(self.rev)
        _nar(self.nar_hash)

    def pin(self) -> Pin:
        return Pin(self.owner, self.repo, self.rev, self.nar_hash)


@dataclass(frozen=True)
class TargetSpec:
    system: str
    kind: str
    bin: str | None
    args: tuple[str, ...]
    fail_pattern: str | None

    def __post_init__(self) -> None:
        if self.system not in SYSTEMS:
            raise ValueError(f"unsupported system {self.system}")
        if any(arg == "" for arg in self.args):
            raise ValueError("args must be non-empty strings")
        if self.kind == "launch":
            if self.bin is None or self.bin == "":
                raise ValueError("launch bin must be non-empty")
            if self.fail_pattern == "":
                raise ValueError("failPattern must be a non-empty string or null")
            return
        if self.kind != "compare":
            raise ValueError(f"unknown kind {self.kind}")
        if self.bin is not None or self.args != () or self.fail_pattern is not None:
            raise ValueError("compare target has launch fields")


@dataclass(frozen=True)
class AppSpec:
    path: str
    locks: tuple[str, ...]
    files: tuple[str, ...]
    targets: tuple[TargetSpec, ...]

    def __post_init__(self) -> None:
        if GUI_PATH.fullmatch(self.path) is None or _dotdot(self.path):
            raise ValueError(f"gui.nix path is {self.path}")
        _unique(self.locks, f"{self.path} locks")
        for lock in self.locks:
            if lock not in LOCKS:
                raise ValueError(f"{self.path} lock is {lock}")
        _unique(self.files, f"{self.path} files")
        for file in self.files:
            _repo_file(file)
        if not self.targets:
            raise ValueError(f"{self.path} needs a target")


@dataclass(frozen=True)
class AppTarget:
    name: str
    path: str
    system: str
    kind: str
    locks: tuple[str, ...]
    files: tuple[str, ...]
    bin: str | None
    args: tuple[str, ...]
    fail_pattern: str | None


@dataclass(frozen=True)
class Decision:
    target: AppTarget
    action: Action
    base_from_head: bool


@dataclass(frozen=True)
class LaunchJob:
    name: str
    path: str
    system: str
    bin: str
    args: tuple[str, ...]
    fail_pattern: str | None
    locks: tuple[LockPin, ...]

    def __post_init__(self) -> None:
        if self.name == "" or self.bin == "":
            raise ValueError("launch job name and bin must be non-empty")
        if GUI_PATH.fullmatch(self.path) is None or _dotdot(self.path):
            raise ValueError(f"{self.name} path is {self.path}")
        if self.system != LINUX:
            raise ValueError(f"{self.name} system is {self.system}")
        if any(arg == "" for arg in self.args):
            raise ValueError(f"{self.name} has an empty arg")
        if self.fail_pattern == "":
            raise ValueError(f"{self.name} failPattern must be a non-empty string or null")
        names = [item.name for item in self.locks]
        if len(names) != len(set(names)):
            raise ValueError(f"{self.name} has duplicate locks")

    def to_json(self) -> dict[str, object]:
        return {
            "name": self.name,
            "path": self.path,
            "system": self.system,
            "bin": self.bin,
            "args": list(self.args),
            "failPattern": self.fail_pattern,
            "locks": [
                {
                    "name": item.name,
                    "owner": item.owner,
                    "repo": item.repo,
                    "rev": item.rev,
                    "narHash": item.nar_hash,
                }
                for item in self.locks
            ],
        }


@dataclass(frozen=True)
class Report:
    lines: tuple[str, ...]
    launches: tuple[LaunchJob, ...]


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


def parse_spec(path: str, data: Any) -> AppSpec:
    if not isinstance(data, dict):
        raise ValueError(f"{path} description is not an object")
    unknown = set(data) - {"locks", "files", "targets"}
    if unknown:
        raise ValueError(f"{path} has unknown keys: {sorted(unknown)}")
    targets = data.get("targets")
    if not isinstance(targets, dict) or not targets:
        raise ValueError(f"{path} targets must be a non-empty object")
    parsed = tuple(_parse_target(path, system, body) for system, body in targets.items())
    return AppSpec(
        path,
        _strings(data.get("locks"), f"{path} locks"),
        _strings(data.get("files"), f"{path} files"),
        parsed,
    )


def display_targets(spec: AppSpec) -> tuple[AppTarget, ...]:
    systems = [target.system for target in spec.targets]
    if len(systems) != len(set(systems)):
        raise ValueError(f"{spec.path} repeats a system")
    launches = [target for target in spec.targets if target.kind == "launch"]
    if len(launches) > 1:
        raise ValueError(f"{spec.path} has more than one launch target")
    if launches and launches[0].system != LINUX:
        raise ValueError(f"{spec.path} launches on {launches[0].system}")
    directory = Path(spec.path).parent.name
    names = _names(directory, spec.targets, launches)
    if len(set(names.values())) != len(names):
        raise ValueError(f"{spec.path} has duplicate names")
    return tuple(_app_target(spec, target, names[target.system]) for target in spec.targets)


def decisions(
    *,
    head: Mapping[str, AppSpec],
    base: Mapping[str, AppSpec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
) -> tuple[Decision, ...]:
    named: list[AppTarget] = []
    for spec in head.values():
        named.extend(display_targets(spec))
    _unique_names([target.name for target in named])
    chosen: list[Decision] = []
    for target in named:
        chosen.append(
            _decide(
                target,
                head=head,
                base=base,
                gui_differs=gui_differs,
                base_files=base_files,
                head_files=head_files,
                helper_differs=helper_differs,
                base_pins=base_pins,
                head_pins=head_pins,
            )
        )
    return tuple(chosen)


def changed_launches(
    *,
    head: Mapping[str, AppSpec],
    base: Mapping[str, AppSpec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
    versions: Mapping[str, tuple[str, str]],
) -> Report:
    lines: list[str] = []
    launches: list[LaunchJob] = []
    for decision in decisions(
        head=head,
        base=base,
        gui_differs=gui_differs,
        base_files=base_files,
        head_files=head_files,
        helper_differs=helper_differs,
        base_pins=base_pins,
        head_pins=head_pins,
    ):
        target = decision.target
        if decision.action == "unchanged":
            lines.append(f"{target.name}: unchanged")
            continue
        pair = versions.get(target.name)
        if pair is None:
            raise ValueError(f"missing versions for {target.name}")
        base_version, head_version = pair
        if base_version == "" or head_version == "":
            raise ValueError(f"empty version for {target.name}")
        if base_version == head_version:
            lines.append(f"{target.name}: {head_version}")
            continue
        lines.append(f"{target.name}: {base_version} -> {head_version}")
        if target.kind != "launch":
            continue
        if target.bin is None:
            raise ValueError(f"{target.name} has no bin")
        launches.append(_launch_job(target, target.bin, head_pins))
    lines.sort()
    launches.sort(key=lambda job: job.name)
    return Report(tuple(lines), tuple(launches))


def flake_url(pin: Pin) -> str:
    return f"github:{pin.owner}/{pin.repo}/{pin.rev}?narHash={quote(pin.nar_hash, safe='')}"


def metadata_expr(root: Path, paths: tuple[str, ...]) -> str:
    if not paths:
        raise ValueError("metadata_expr needs at least one gui.nix")
    fields = "\n".join(
        "  "
        + nix_string(path)
        + " = gui.describe "
        + nix_string(path)
        + " "
        + nix_path(_contained(root, path))
        + ";"
        for path in paths
    )
    return f"let\n  gui = import {nix_path(root / 'lib/gui-app.nix')};\nin\n{{\n{fields}\n}}\n"


def versions_expr(root: Path, targets: tuple[AppTarget, ...], pins: Mapping[str, Pin]) -> str:
    if not targets:
        raise ValueError("versions_expr needs at least one app")
    _unique_names([target.name for target in targets])
    used = _used_locks(targets, pins)
    fields = "\n".join(_version_field(root, target) for target in targets)
    return (
        "let\n"
        f"  gui = import {nix_path(root / 'lib/gui-app.nix')};\n"
        f"  inputs = {_inputs_attr(pins, used)};\n"
        f"{_pkgs_by_system()}\n"
        "in\n"
        "{\n"
        f"{fields}\n"
        "}\n"
    )


def build_expr(job: LaunchJob, root: Path) -> str:
    pins = {item.name: item.pin() for item in job.locks}
    used = set(pins)
    return (
        "let\n"
        f"  gui = import {nix_path(root / 'lib/gui-app.nix')};\n"
        f"  spec = import {nix_path(_contained(root, job.path))};\n"
        f"  inputs = {_inputs_attr(pins, used)};\n"
        "  pkgs = import inputs.nixpkgs {\n"
        f"    system = {nix_string(job.system)};\n"
        "    config.allowUnfree = true;\n"
        "  };\n"
        "in\n"
        "gui.packageOf {\n"
        "  inherit spec pkgs inputs;\n"
        f"  system = {nix_string(job.system)};\n"
        "}\n"
    )


def job_from_json(data: Mapping[str, Any]) -> LaunchJob:
    unknown = set(data) - _JOB_KEYS
    if unknown:
        raise ValueError(f"APP_JOB has unknown keys: {sorted(unknown)}")
    args = data.get("args")
    if not isinstance(args, list) or not all(isinstance(item, str) for item in args):
        raise ValueError("APP_JOB args must be a list of strings")
    if "failPattern" not in data:
        raise ValueError("APP_JOB failPattern must be a string or null")
    fail_pattern = data.get("failPattern")
    if fail_pattern is not None and not isinstance(fail_pattern, str):
        raise ValueError("APP_JOB failPattern must be a string or null")
    locks = data.get("locks")
    if not isinstance(locks, list):
        raise ValueError("APP_JOB locks must be a list")
    return LaunchJob(
        _require_str(data, "name"),
        _require_str(data, "path"),
        _require_str(data, "system"),
        _require_str(data, "bin"),
        tuple(args),
        fail_pattern,
        tuple(_lock_pin(item) for item in locks),
    )


def _decide(
    target: AppTarget,
    *,
    head: Mapping[str, AppSpec],
    base: Mapping[str, AppSpec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
) -> Decision:
    if target.path not in head or target.path not in base or target.path not in gui_differs:
        raise ValueError(f"missing records for {target.path}")
    changed_files = _files_differ(target.files, base_files, head_files)
    changed_locks = _locks_differ(target.locks, base_pins, head_pins)
    base_spec = base[target.path]
    if base_spec is None:
        if changed_files:
            raise ValueError(f"{target.name}: base version unknown")
        if changed_locks:
            return Decision(target, "eval", True)
        return Decision(target, "unchanged", False)
    base_names = {item.name for item in display_targets(base_spec)}
    if target.name not in base_names:
        raise ValueError(f"{target.name}: base version unknown")
    expression_differs = gui_differs[target.path] or changed_files or helper_differs
    if expression_differs or changed_locks:
        return Decision(target, "eval", not expression_differs)
    return Decision(target, "unchanged", False)


def _names(
    directory: str, targets: tuple[TargetSpec, ...], launches: list[TargetSpec]
) -> dict[str, str]:
    if len(targets) == 1:
        return {targets[0].system: directory}
    names: dict[str, str] = {}
    if launches:
        names[launches[0].system] = directory
        rest = [target for target in targets if target.kind != "launch"]
    else:
        rest = list(targets)
    for target in rest:
        names[target.system] = _side_name(directory, target.system)
    return names


def _side_name(directory: str, system: str) -> str:
    if system == LINUX:
        return f"{directory}-linux"
    if system == DARWIN:
        return f"{directory}-macos"
    raise ValueError(f"unsupported system {system}")


def _app_target(spec: AppSpec, target: TargetSpec, name: str) -> AppTarget:
    return AppTarget(
        name,
        spec.path,
        target.system,
        target.kind,
        spec.locks,
        spec.files,
        target.bin,
        target.args,
        target.fail_pattern,
    )


def _launch_job(target: AppTarget, bin_name: str, head_pins: Mapping[str, Pin]) -> LaunchJob:
    locks: list[LockPin] = []
    for name in target.locks:
        pin = head_pins.get(name)
        if pin is None:
            raise ValueError(f"missing pin {name}")
        locks.append(LockPin(name, pin.owner, pin.repo, pin.rev, pin.nar_hash))
    return LaunchJob(
        target.name,
        target.path,
        target.system,
        bin_name,
        target.args,
        target.fail_pattern,
        tuple(locks),
    )


def _files_differ(
    files: tuple[str, ...],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
) -> bool:
    for path in files:
        if path not in head_files:
            raise ValueError(f"missing head file {path}")
        if path not in base_files:
            raise ValueError(f"missing base file {path}")
        if base_files[path] != head_files[path]:
            return True
    return False


def _locks_differ(
    locks: tuple[str, ...], base_pins: Mapping[str, Pin], head_pins: Mapping[str, Pin]
) -> bool:
    changed = False
    for name in locks:
        if name not in base_pins or name not in head_pins:
            raise ValueError(f"missing pin {name}")
        if base_pins[name] != head_pins[name]:
            changed = True
    return changed


def _used_locks(targets: tuple[AppTarget, ...], pins: Mapping[str, Pin]) -> set[str]:
    used: set[str] = set()
    for target in targets:
        for name in target.locks:
            if name not in LOCKS:
                raise ValueError(f"unknown lock {name}")
            if name not in pins:
                raise ValueError(f"missing pin {name}")
            used.add(name)
    return used


def _inputs_attr(pins: Mapping[str, Pin], used: set[str]) -> str:
    lines: list[str] = []
    for name in LOCKS:
        if name in used:
            pin = pins.get(name)
            if pin is None:
                raise ValueError(f"missing pin {name}")
            lines.append(f"    {name} = (builtins.getFlake {nix_string(flake_url(pin))}).outPath;")
        else:
            lines.append(f"    {name} = throw {nix_string(f'{name} is unused')};")
    return "{\n" + "\n".join(lines) + "\n  }"


def _pkgs_by_system() -> str:
    bodies = [
        f"    {nix_string(system)} = import inputs.nixpkgs {{\n"
        f"      system = {nix_string(system)};\n"
        "      config.allowUnfree = true;\n"
        "    };"
        for system in SYSTEMS
    ]
    return "  pkgsBySystem = {\n" + "\n".join(bodies) + "\n  };"


def _version_field(root: Path, target: AppTarget) -> str:
    system = nix_string(target.system)
    return (
        f"  {nix_string(target.name)} = gui.versionOf {{\n"
        f"    spec = import {nix_path(_contained(root, target.path))};\n"
        f"    system = {system};\n"
        f"    pkgs = pkgsBySystem.{system};\n"
        "    inherit inputs;\n"
        "  };"
    )


def _parse_target(path: str, system: Any, body: Any) -> TargetSpec:
    where = f"{path} targets.{system}"
    if not isinstance(system, str):
        raise ValueError(f"{path} target name is not a string")
    if not isinstance(body, dict):
        raise ValueError(f"{where} must be an object")
    kind = body.get("kind")
    if kind == "compare":
        if set(body) != {"kind"}:
            raise ValueError(f"{where} has unexpected keys")
        return TargetSpec(system, "compare", None, (), None)
    if kind != "launch":
        raise ValueError(f"{where} kind is {kind!r}")
    if set(body) != {"kind", "bin", "args", "failPattern"}:
        raise ValueError(f"{where} has unexpected keys")
    args = body.get("args")
    if not isinstance(args, list) or not all(isinstance(item, str) for item in args):
        raise ValueError(f"{where} args must be a list of strings")
    fail_pattern = body.get("failPattern")
    if fail_pattern is not None and not isinstance(fail_pattern, str):
        raise ValueError(f"{where} failPattern must be a string or null")
    bin_name = body.get("bin")
    if not isinstance(bin_name, str):
        raise ValueError(f"{where} bin must be a string")
    return TargetSpec(system, "launch", bin_name, tuple(args), fail_pattern)


def _lock_pin(item: Any) -> LockPin:
    if not isinstance(item, dict):
        raise ValueError("APP_JOB locks must be objects")
    unknown = set(item) - _LOCK_KEYS
    if unknown:
        raise ValueError(f"APP_JOB lock has unknown keys: {sorted(unknown)}")
    return LockPin(
        _require_str(item, "name"),
        _require_str(item, "owner"),
        _require_str(item, "repo"),
        _require_str(item, "rev"),
        _require_str(item, "narHash"),
    )


def _strings(value: Any, label: str) -> tuple[str, ...]:
    if not isinstance(value, list) or not all(
        isinstance(item, str) and item != "" for item in value
    ):
        raise ValueError(f"{label} must be a list of non-empty strings")
    return tuple(value)


def _require_str(data: Mapping[str, Any], key: str) -> str:
    value = data.get(key)
    if not isinstance(value, str) or value == "":
        raise ValueError(f"APP_JOB {key} must be a string")
    return value


def _unique(items: tuple[str, ...], label: str) -> None:
    if len(items) != len(set(items)):
        raise ValueError(f"{label} has a duplicate")


def _unique_names(names: list[str]) -> None:
    if len(names) != len(set(names)):
        raise ValueError(f"duplicate app names: {names}")


def _repo_file(path: str) -> None:
    if _dotdot(path) or path.startswith("/") or path.endswith("/"):
        raise ValueError(f"path must stay in the repo: {path}")
    parts = path.split("/")
    if not parts or any(PART.fullmatch(part) is None for part in parts):
        raise ValueError(f"path must stay in the repo: {path}")


def _dotdot(path: str) -> bool:
    return any(part in ("", ".", "..") for part in path.split("/"))


def _contained(root: Path, relative: str) -> Path:
    _repo_file(relative)
    path = (root / relative).resolve()
    root_resolved = root.resolve()
    if path != root_resolved and root_resolved not in path.parents:
        raise ValueError(f"path must stay in the repo: {relative}")
    return path


def _rev(rev: str) -> None:
    if REV.fullmatch(rev) is None:
        raise ValueError(f"rev is not 40 hex characters: {rev}")


def _nar(nar_hash: str) -> None:
    if NAR.fullmatch(nar_hash) is None:
        raise ValueError(f"narHash is not a sha256 SRI: {nar_hash}")


def _github_name(value: str, label: str) -> None:
    if GITHUB_NAME.fullmatch(value) is None:
        raise ValueError(f"{label} is not a GitHub name: {value}")


def nix_string(value: str) -> str:
    if "\n" in value or "${" in value or "\x00" in value:
        raise ValueError(f"cannot embed {value!r} in a Nix string")
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def nix_path(path: Path) -> str:
    text = path.as_posix()
    if not text.startswith("/") or '"' in text or "${" in text or "\n" in text:
        raise ValueError(f"cannot embed path {text}")
    return f"(/. + {nix_string(text)})"
