import json
import re
from collections.abc import Mapping
from pathlib import Path
from typing import Any, Literal, TypedDict
from urllib.parse import quote

REV = re.compile(r"^[0-9a-f]{40}$")
SHA256 = re.compile(r"^[0-9a-f]{64}$")
NAR = re.compile(r"^sha256-[A-Za-z0-9+/]+={0,2}$")
FORMATS = frozenset({"zip", "dmg", "pkg"})
GITHUB_NAME = re.compile(r"^[A-Za-z0-9_.-]+$")
PART = re.compile(r"^[A-Za-z0-9._-]+$")
GUI_PATH = re.compile(r"^home-manager/common/apps(?:/[A-Za-z0-9._-]+)+/gui\.nix$")
LOCKS = ("nixpkgs", "nixpkgs-discord")
LINUX = "x86_64-linux"
DARWIN = "aarch64-darwin"
SYSTEMS = (LINUX, DARWIN)
OS = {LINUX: "ubuntu-latest", DARWIN: "macos-latest"}
_JOB_KEYS = {
    "name",
    "path",
    "system",
    "os",
    "bin",
    "args",
    "failPattern",
    "app",
    "format",
    "url",
    "sha256",
    "locks",
}
_LOCK_KEYS = {"name", "owner", "repo", "rev", "narHash"}
Action = Literal["unchanged", "eval"]
Pin = TypedDict("Pin", {"owner": str, "repo": str, "rev": str, "nar_hash": str})
Target = TypedDict(
    "Target",
    {
        "system": str,
        "kind": str,
        "bin": str | None,
        "args": tuple[str, ...],
        "fail_pattern": str | None,
        "app": str | None,
        "format": str | None,
        "url": str | None,
        "sha256": str | None,
    },
)
Spec = TypedDict(
    "Spec",
    {
        "path": str,
        "locks": tuple[str, ...],
        "files": tuple[str, ...],
        "targets": tuple[Target, ...],
    },
)
App = TypedDict(
    "App",
    {
        "name": str,
        "path": str,
        "system": str,
        "kind": str,
        "locks": tuple[str, ...],
        "files": tuple[str, ...],
        "bin": str | None,
        "args": tuple[str, ...],
        "fail_pattern": str | None,
        "app": str | None,
        "format": str | None,
        "url": str | None,
        "sha256": str | None,
    },
)
Choice = TypedDict("Choice", {"app": App, "action": Action, "base_from_head": bool})
Lock = TypedDict("Lock", {"name": str, "owner": str, "repo": str, "rev": str, "nar_hash": str})
Job = TypedDict(
    "Job",
    {
        "name": str,
        "path": str,
        "system": str,
        "os": str,
        "bin": str | None,
        "args": tuple[str, ...],
        "fail_pattern": str | None,
        "app": str | None,
        "format": str | None,
        "url": str | None,
        "sha256": str | None,
        "locks": tuple[Lock, ...],
    },
)


def make_pin(owner: str, repo: str, rev: str, nar_hash: str) -> Pin:
    _github_name(owner, "owner")
    _github_name(repo, "repo")
    _rev(rev)
    _nar(nar_hash)
    return {"owner": owner, "repo": repo, "rev": rev, "nar_hash": nar_hash}


def make_target(
    system: str,
    kind: str,
    bin_name: str | None,
    args: tuple[str, ...],
    fail_pattern: str | None,
) -> Target:
    return _target(system, kind, bin_name, args, fail_pattern, None, None, None, None)


def make_app_target(
    system: str, app: str, args: tuple[str, ...], fail_pattern: str | None
) -> Target:
    return _target(system, "launch", None, args, fail_pattern, app, None, None, None)


def make_archive_target(
    system: str,
    app: str,
    archive_format: str,
    url: str,
    sha256: str,
    args: tuple[str, ...],
    fail_pattern: str | None,
) -> Target:
    return _target(system, "launch", None, args, fail_pattern, app, archive_format, url, sha256)


def make_spec(
    path: str, locks: tuple[str, ...], files: tuple[str, ...], targets: tuple[Target, ...]
) -> Spec:
    if GUI_PATH.fullmatch(path) is None or _dotdot(path):
        raise ValueError(f"gui.nix path is {path}")
    _unique(locks, f"{path} locks")
    for lock in locks:
        if lock not in LOCKS:
            raise ValueError(f"{path} lock is {lock}")
    _unique(files, f"{path} files")
    for file in files:
        _repo_file(file)
    if not targets:
        raise ValueError(f"{path} needs a target")
    return {"path": path, "locks": locks, "files": files, "targets": targets}


def make_lock(name: str, owner: str, repo: str, rev: str, nar_hash: str) -> Lock:
    if name not in LOCKS:
        raise ValueError(f"unknown lock {name}")
    _github_name(owner, "owner")
    _github_name(repo, "repo")
    _rev(rev)
    _nar(nar_hash)
    return {"name": name, "owner": owner, "repo": repo, "rev": rev, "nar_hash": nar_hash}


def make_job(
    name: str,
    path: str,
    system: str,
    bin_name: str | None,
    args: tuple[str, ...],
    fail_pattern: str | None,
    locks: tuple[Lock, ...],
    app: str | None,
    archive_format: str | None,
    url: str | None,
    sha256: str | None,
) -> Job:
    if name == "":
        raise ValueError("launch job name must be non-empty")
    if GUI_PATH.fullmatch(path) is None or _dotdot(path):
        raise ValueError(f"{name} path is {path}")
    os_name = OS.get(system)
    if os_name is None:
        raise ValueError(f"{name} system is {system}")
    _launch_fields(name, system, bin_name, app, archive_format, url, sha256)
    if any(arg == "" for arg in args):
        raise ValueError(f"{name} has an empty arg")
    if fail_pattern == "":
        raise ValueError(f"{name} failPattern must be a non-empty string or null")
    lock_names = [item["name"] for item in locks]
    if len(lock_names) != len(set(lock_names)):
        raise ValueError(f"{name} has duplicate locks")
    return {
        "name": name,
        "path": path,
        "system": system,
        "os": os_name,
        "bin": bin_name,
        "args": args,
        "fail_pattern": fail_pattern,
        "app": app,
        "format": archive_format,
        "url": url,
        "sha256": sha256,
        "locks": locks,
    }


def job_json(job: Job) -> dict[str, object]:
    return {
        "name": job["name"],
        "path": job["path"],
        "system": job["system"],
        "os": job["os"],
        "bin": job["bin"],
        "args": list(job["args"]),
        "failPattern": job["fail_pattern"],
        "app": job["app"],
        "format": job["format"],
        "url": job["url"],
        "sha256": job["sha256"],
        "locks": [
            {
                "name": item["name"],
                "owner": item["owner"],
                "repo": item["repo"],
                "rev": item["rev"],
                "narHash": item["nar_hash"],
            }
            for item in job["locks"]
        ],
    }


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
    return make_pin(owner, repo, rev, nar_hash)


def pins_differ(base: Mapping[str, Pin], head: Mapping[str, Pin]) -> bool:
    for name in LOCKS:
        if name not in base or name not in head:
            raise ValueError(f"missing pin {name}")
        if base[name] != head[name]:
            return True
    return False


def parse_spec(path: str, data: Any) -> Spec:
    if not isinstance(data, dict):
        raise ValueError(f"{path} description is not an object")
    unknown = set(data) - {"locks", "files", "targets"}
    if unknown:
        raise ValueError(f"{path} has unknown keys: {sorted(unknown)}")
    targets = data.get("targets")
    if not isinstance(targets, dict) or not targets:
        raise ValueError(f"{path} targets must be a non-empty object")
    parsed = tuple(_parse_target(path, system, body) for system, body in targets.items())
    return make_spec(
        path,
        _strings(data.get("locks"), f"{path} locks"),
        _strings(data.get("files"), f"{path} files"),
        parsed,
    )


def display_targets(spec: Spec) -> tuple[App, ...]:
    systems = [target["system"] for target in spec["targets"]]
    if len(systems) != len(set(systems)):
        raise ValueError(f"{spec['path']} repeats a system")
    launches = [target for target in spec["targets"] if target["kind"] == "launch"]
    directory = Path(spec["path"]).parent.name
    names = _names(directory, spec["targets"], launches)
    if len(set(names.values())) != len(names):
        raise ValueError(f"{spec['path']} has duplicate names")
    return tuple(_named_app(spec, target, names[target["system"]]) for target in spec["targets"])


def decisions(
    *,
    head: Mapping[str, Spec],
    base: Mapping[str, Spec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
) -> tuple[Choice, ...]:
    named: list[App] = []
    for spec in head.values():
        named.extend(display_targets(spec))
    _unique_names([target["name"] for target in named])
    return tuple(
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
        for target in named
    )


def changed_launches(
    *,
    head: Mapping[str, Spec],
    base: Mapping[str, Spec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
    versions: Mapping[str, tuple[str, str]],
) -> tuple[tuple[str, ...], tuple[Job, ...]]:
    lines: list[str] = []
    launches: list[Job] = []
    for item in decisions(
        head=head,
        base=base,
        gui_differs=gui_differs,
        base_files=base_files,
        head_files=head_files,
        helper_differs=helper_differs,
        base_pins=base_pins,
        head_pins=head_pins,
    ):
        target = item["app"]
        if item["action"] == "unchanged":
            lines.append(f"{target['name']}: unchanged")
            continue
        pair = versions.get(target["name"])
        if pair is None:
            raise ValueError(f"missing versions for {target['name']}")
        base_version, head_version = pair
        if base_version == "" or head_version == "":
            raise ValueError(f"empty version for {target['name']}")
        if base_version == head_version:
            lines.append(f"{target['name']}: {head_version}")
            continue
        lines.append(f"{target['name']}: {base_version} -> {head_version}")
        if target["kind"] != "launch":
            continue
        launches.append(_launch_job(target, head_pins))
    lines.sort()
    launches.sort(key=lambda job: job["name"])
    return tuple(lines), tuple(launches)


def flake_url(pin: Pin) -> str:
    nar_hash = quote(pin["nar_hash"], safe="")
    return f"github:{pin['owner']}/{pin['repo']}/{pin['rev']}?narHash={nar_hash}"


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


def versions_expr(
    root: Path,
    targets: tuple[App, ...],
    pins: Mapping[str, Pin],
    gui_root: Path | None = None,
) -> str:
    if not targets:
        raise ValueError("versions_expr needs at least one app")
    _unique_names([target["name"] for target in targets])
    used = _used_locks(targets, pins)
    fields = "\n".join(_version_field(root, target) for target in targets)
    # Read versions with the checkout's gui-app.nix so both trees share the current reader.
    gui = root if gui_root is None else gui_root
    return (
        "let\n"
        f"  gui = import {nix_path(gui / 'lib/gui-app.nix')};\n"
        f"  inputs = {_inputs_attr(pins, used)};\n"
        f"{_pkgs_by_system()}\n"
        "in\n"
        "{\n"
        f"{fields}\n"
        "}\n"
    )


def build_expr(job: Job, root: Path) -> str:
    pins = {
        item["name"]: make_pin(item["owner"], item["repo"], item["rev"], item["nar_hash"])
        for item in job["locks"]
    }
    return (
        "let\n"
        f"  gui = import {nix_path(root / 'lib/gui-app.nix')};\n"
        f"  spec = import {nix_path(_contained(root, job['path']))};\n"
        f"  inputs = {_inputs_attr(pins, set(pins))};\n"
        "  pkgs = import inputs.nixpkgs {\n"
        f"    system = {nix_string(job['system'])};\n"
        "    config.allowUnfree = true;\n"
        "  };\n"
        "in\n"
        "gui.packageOf {\n"
        "  inherit spec pkgs inputs;\n"
        f"  system = {nix_string(job['system'])};\n"
        "}\n"
    )


def job_from_json(data: Mapping[str, Any]) -> Job:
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
    system = _require_str(data, "system")
    os_name = OS.get(system)
    if os_name is None or data.get("os") != os_name:
        raise ValueError(f"APP_JOB os does not match {system}")
    return make_job(
        _require_str(data, "name"),
        _require_str(data, "path"),
        system,
        _nullable_str(data, "bin", "APP_JOB"),
        tuple(args),
        fail_pattern,
        tuple(_lock(item) for item in locks),
        _nullable_str(data, "app", "APP_JOB"),
        _nullable_str(data, "format", "APP_JOB"),
        _nullable_str(data, "url", "APP_JOB"),
        _nullable_str(data, "sha256", "APP_JOB"),
    )


def _target(
    system: str,
    kind: str,
    bin_name: str | None,
    args: tuple[str, ...],
    fail_pattern: str | None,
    app: str | None,
    archive_format: str | None,
    url: str | None,
    sha256: str | None,
) -> Target:
    if system not in SYSTEMS:
        raise ValueError(f"unsupported system {system}")
    if any(arg == "" for arg in args):
        raise ValueError("args must be non-empty strings")
    if kind == "compare":
        if (
            args != ()
            or bin_name is not None
            or fail_pattern is not None
            or app is not None
            or archive_format is not None
            or url is not None
            or sha256 is not None
        ):
            raise ValueError("compare target has launch fields")
        return {
            "system": system,
            "kind": kind,
            "bin": None,
            "args": (),
            "fail_pattern": None,
            "app": None,
            "format": None,
            "url": None,
            "sha256": None,
        }
    if kind != "launch":
        raise ValueError(f"unknown kind {kind}")
    if fail_pattern == "":
        raise ValueError("failPattern must be a non-empty string or null")
    _launch_shape("launch", system, bin_name, app, archive_format, url, sha256)
    return {
        "system": system,
        "kind": kind,
        "bin": bin_name,
        "args": args,
        "fail_pattern": fail_pattern,
        "app": app,
        "format": archive_format,
        "url": url,
        "sha256": sha256,
    }


def _launch_fields(
    name: str,
    system: str,
    bin_name: str | None,
    app: str | None,
    archive_format: str | None,
    url: str | None,
    sha256: str | None,
) -> None:
    _launch_shape(name, system, bin_name, app, archive_format, url, sha256)


def _launch_shape(
    label: str,
    system: str,
    bin_name: str | None,
    app: str | None,
    archive_format: str | None,
    url: str | None,
    sha256: str | None,
) -> None:
    if system == LINUX:
        if bin_name is None or bin_name == "":
            raise ValueError(f"{label} bin must be non-empty")
        if app is not None or archive_format is not None or url is not None or sha256 is not None:
            raise ValueError(f"{label} has darwin fields")
        return
    if system != DARWIN:
        raise ValueError(f"{label} system is {system}")
    if bin_name is not None:
        raise ValueError(f"{label} has a bin")
    if app is None or app == "":
        raise ValueError(f"{label} app must be non-empty")
    _archive(label, archive_format, url, sha256)


def _archive(label: str, archive_format: str | None, url: str | None, sha256: str | None) -> None:
    if archive_format is None and url is None and sha256 is None:
        return
    if archive_format not in FORMATS:
        raise ValueError(f"{label} format is {archive_format}")
    if url is None or not url.startswith("https://") or len(url) <= len("https://"):
        raise ValueError(f"{label} url must be an https URL")
    if sha256 is None or SHA256.fullmatch(sha256) is None:
        raise ValueError(f"{label} sha256 must be 64 hex characters")


def _decide(
    target: App,
    *,
    head: Mapping[str, Spec],
    base: Mapping[str, Spec | None],
    gui_differs: Mapping[str, bool],
    base_files: Mapping[str, str | None],
    head_files: Mapping[str, str],
    helper_differs: bool,
    base_pins: Mapping[str, Pin],
    head_pins: Mapping[str, Pin],
) -> Choice:
    if (
        target["path"] not in head
        or target["path"] not in base
        or target["path"] not in gui_differs
    ):
        raise ValueError(f"missing records for {target['path']}")
    changed_files = _files_differ(target["files"], base_files, head_files)
    changed_locks = _locks_differ(target["locks"], base_pins, head_pins)
    base_spec = base[target["path"]]
    if base_spec is None:
        if changed_files:
            raise ValueError(f"{target['name']}: base version unknown")
        if changed_locks:
            return {"app": target, "action": "eval", "base_from_head": True}
        return {"app": target, "action": "unchanged", "base_from_head": False}
    base_names = {item["name"] for item in display_targets(base_spec)}
    if target["name"] not in base_names:
        raise ValueError(f"{target['name']}: base version unknown")
    expression_differs = gui_differs[target["path"]] or changed_files or helper_differs
    if expression_differs or changed_locks:
        return {"app": target, "action": "eval", "base_from_head": not expression_differs}
    return {"app": target, "action": "unchanged", "base_from_head": False}


def _names(directory: str, targets: tuple[Target, ...], launches: list[Target]) -> dict[str, str]:
    if len(targets) == 1:
        return {targets[0]["system"]: directory}
    linux_launches = [target for target in launches if target["system"] == LINUX]
    if len(linux_launches) == 1:
        primary: str | None = LINUX
    elif len(launches) == 1:
        primary = launches[0]["system"]
    else:
        primary = None
    return {
        target["system"]: directory
        if target["system"] == primary
        else _side_name(directory, target["system"])
        for target in targets
    }


def _side_name(directory: str, system: str) -> str:
    if system == LINUX:
        return f"{directory}-linux"
    if system == DARWIN:
        return f"{directory}-macos"
    raise ValueError(f"unsupported system {system}")


def _named_app(spec: Spec, target: Target, name: str) -> App:
    return {
        "name": name,
        "path": spec["path"],
        "system": target["system"],
        "kind": target["kind"],
        "locks": spec["locks"],
        "files": spec["files"],
        "bin": target["bin"],
        "args": target["args"],
        "fail_pattern": target["fail_pattern"],
        "app": target["app"],
        "format": target["format"],
        "url": target["url"],
        "sha256": target["sha256"],
    }


def _launch_job(target: App, head_pins: Mapping[str, Pin]) -> Job:
    locks: list[Lock] = []
    for name in target["locks"]:
        pin = head_pins.get(name)
        if pin is None:
            raise ValueError(f"missing pin {name}")
        locks.append(make_lock(name, pin["owner"], pin["repo"], pin["rev"], pin["nar_hash"]))
    return make_job(
        target["name"],
        target["path"],
        target["system"],
        target["bin"],
        target["args"],
        target["fail_pattern"],
        tuple(locks),
        target["app"],
        target["format"],
        target["url"],
        target["sha256"],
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


def _used_locks(targets: tuple[App, ...], pins: Mapping[str, Pin]) -> set[str]:
    used: set[str] = set()
    for target in targets:
        for name in target["locks"]:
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


def _version_field(root: Path, target: App) -> str:
    system = nix_string(target["system"])
    return (
        f"  {nix_string(target['name'])} = gui.versionOf {{\n"
        f"    spec = import {nix_path(_contained(root, target['path']))};\n"
        f"    system = {system};\n"
        f"    pkgs = pkgsBySystem.{system};\n"
        "    inherit inputs;\n"
        "  };"
    )


def _parse_target(path: str, system: Any, body: Any) -> Target:
    where = f"{path} targets.{system}"
    if not isinstance(system, str):
        raise ValueError(f"{path} target name is not a string")
    if not isinstance(body, dict):
        raise ValueError(f"{where} must be an object")
    kind = body.get("kind")
    if kind == "compare":
        if set(body) != {"kind"}:
            raise ValueError(f"{where} has unexpected keys")
        return make_target(system, "compare", None, (), None)
    if kind != "launch":
        raise ValueError(f"{where} kind is {kind!r}")
    required = {"kind", "bin", "args", "failPattern"}
    optional = {"app", "format", "url", "sha256"}
    if not required <= set(body) or not set(body) <= required | optional:
        raise ValueError(f"{where} has unexpected keys")
    args = body.get("args")
    if not isinstance(args, list) or not all(isinstance(item, str) for item in args):
        raise ValueError(f"{where} args must be a list of strings")
    fail_pattern = body.get("failPattern")
    if fail_pattern is not None and not isinstance(fail_pattern, str):
        raise ValueError(f"{where} failPattern must be a string or null")
    return _target(
        system,
        "launch",
        _nullable_str(body, "bin", where),
        tuple(args),
        fail_pattern,
        _absent_str(body, "app", where),
        _absent_str(body, "format", where),
        _absent_str(body, "url", where),
        _absent_str(body, "sha256", where),
    )


def _lock(item: Any) -> Lock:
    if not isinstance(item, dict):
        raise ValueError("APP_JOB locks must be objects")
    unknown = set(item) - _LOCK_KEYS
    if unknown:
        raise ValueError(f"APP_JOB lock has unknown keys: {sorted(unknown)}")
    return make_lock(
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


def _absent_str(data: Mapping[str, Any], key: str, label: str) -> str | None:
    if key not in data:
        return None
    return _nullable_str(data, key, label)


def _nullable_str(data: Mapping[str, Any], key: str, label: str) -> str | None:
    if key not in data:
        raise ValueError(f"{label} {key} is missing")
    value = data[key]
    if value is None:
        return None
    if not isinstance(value, str) or value == "":
        raise ValueError(f"{label} {key} must be a string or null")
    return value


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
