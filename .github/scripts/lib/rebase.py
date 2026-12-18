import json
import re
from pathlib import Path
from typing import Any

from .commands import capture, capture_text, exit_code, try_run
from .errors import CommandError, ConflictError, LockRegressionError, RebaseStalledError

HUNK = re.compile(r"<<<<<<< [^\n]*\n(.*?)\n=======\n(.*?)>>>>>>> [^\n]*\n", re.S)
MERGE_TREE = ("git", "merge-tree", "--write-tree", "origin/main")


def conflicts_with_main(branch: str) -> bool:
    code = exit_code(*MERGE_TREE, branch)
    if code > 1:
        raise CommandError((*MERGE_TREE, branch))
    return code == 1


def version(side: str) -> tuple[int, ...] | None:
    found = re.findall(r"\d+(?:\.\d+)+", side)
    return tuple(int(part) for part in found[-1].split(".")) if found else None


NO_VERSION = "conflict hunk carries no version to compare"
GUI_VERSION = re.compile(r"^\s*version = \w+\.version;", re.M)
HASH = re.compile(r'^\s*(?:dmg|zip)?[Ss]ha256 = "([0-9a-fA-F]+)";', re.M)


def quoted(text: str, name: str) -> list[str]:
    return re.findall(rf'^\s*{re.escape(name)} = "([^"]*)";', text, re.M)


def one(values: list[str], path: str, reason: str) -> str:
    if len(values) != 1:
        raise ConflictError(path, reason)
    return values[0]


def parse_version(value: str, path: str) -> tuple[int, ...]:
    if re.fullmatch(r"\d+(?:\.\d+)+", value) is None:
        raise ConflictError(path, NO_VERSION)
    return tuple(int(part) for part in value.split("."))


def replace_quoted(text: str, name: str, value: str, path: str) -> str:
    pattern = re.compile(rf'^(\s*{re.escape(name)} = ")[^"]*(";)', re.M)

    def repl(match: re.Match[str]) -> str:
        return f"{match.group(1)}{value}{match.group(2)}"

    updated, count = pattern.subn(repl, text, count=1)
    if count != 1:
        raise ConflictError(path, f"missing {name} binding")
    return updated


def reads_gui(text: str) -> bool:
    return "import ./gui.nix" in text and GUI_VERSION.search(text) is not None


def gui_and_literal(ours: str, theirs: str) -> tuple[str, str] | None:
    ours_gui = reads_gui(ours)
    if ours_gui == reads_gui(theirs):
        return None
    if ours_gui:
        return ours, theirs
    return theirs, ours


def stage_gui_bump(path: str, literal: str) -> str | None:
    new_version = one(quoted(literal, "version"), path, NO_VERSION)
    new_numbers = parse_version(new_version, path)
    new_hash = one(HASH.findall(literal), path, "conflict hunk carries no sha256 to compare")
    new_build = quoted(literal, "build")
    if len(new_build) > 1:
        raise ConflictError(path, "conflict hunk carries no build to compare")

    gui = Path(path).parent / "gui.nix"
    gui_path = str(gui)
    if not gui.is_file():
        raise ConflictError(path, "gui.nix is missing")
    text = gui.read_text(encoding="utf-8")
    current = one(quoted(text, "version"), gui_path, NO_VERSION)
    url = one(quoted(text, "url"), gui_path, "gui.nix version is not interpolated into its URL")
    if "${version}" not in url:
        raise ConflictError(gui_path, "gui.nix version is not interpolated into its URL")
    if new_numbers < parse_version(current, gui_path):
        return None
    if "${build}" in url and len(new_build) != 1:
        raise ConflictError(path, "conflict hunk carries no build to compare")
    updated = text
    if new_numbers > parse_version(current, gui_path):
        updated = replace_quoted(updated, "version", new_version, gui_path)
    updated = replace_quoted(updated, "sha256", new_hash, gui_path)
    if len(new_build) == 1:
        updated = replace_quoted(updated, "build", new_build[0], gui_path)
    if updated == text:
        return None
    gui.write_text(updated, encoding="utf-8")
    return gui_path


def keep_newer_version(path: str) -> list[str]:
    staged = [path]

    def keep_newer(match: re.Match[str]) -> str:
        ours, theirs = match.group(1), match.group(2)
        pair = gui_and_literal(ours, theirs)
        if pair is not None:
            gui_side, literal = pair
            extra = stage_gui_bump(path, literal)
            if extra is not None:
                staged.append(extra)
            return gui_side + "\n"
        ours_version, theirs_version = version(ours), version(theirs)
        if ours_version is None or theirs_version is None:
            raise ConflictError(path, NO_VERSION)
        return theirs if theirs_version >= ours_version else ours + "\n"

    file = Path(path)
    file.write_text(HUNK.sub(keep_newer, file.read_text(encoding="utf-8")), encoding="utf-8")
    return staged


def last_modified(node: dict[str, Any]) -> int | None:
    stamp: int | None = node.get("locked", {}).get("lastModified")
    return stamp


def check_lock(main_lock: bytes | str, branch_lock: bytes | str) -> None:
    on_main: dict[str, Any] = json.loads(main_lock)["nodes"]
    on_branch: dict[str, Any] = json.loads(branch_lock)["nodes"]

    def parents(name: str) -> list[str]:
        # A list value is a follows path, not an edge, so only string values name a child node.
        return [
            parent for parent, node in on_main.items() if name in node.get("inputs", {}).values()
        ]

    def moved_forward(name: str, seen: frozenset[str]) -> bool:
        if name in seen:
            return False
        main_stamp = last_modified(on_main[name])
        if main_stamp is None:
            return False
        if name not in on_branch:
            return dropped_by_newer_parent(name, seen)
        branch_stamp = last_modified(on_branch[name])
        return branch_stamp is not None and branch_stamp > main_stamp

    def dropped_by_newer_parent(name: str, seen: frozenset[str]) -> bool:
        # A node can vanish only because an upstream release stopped depending on it.
        found = parents(name)
        return bool(found) and all(moved_forward(parent, seen | {name}) for parent in found)

    older = []
    for name, node in on_main.items():
        stamp = last_modified(node)
        if stamp is None:
            continue
        if name in on_branch:
            if (last_modified(on_branch[name]) or 0) < stamp:
                older.append(name)
        elif not dropped_by_newer_parent(name, frozenset()):
            older.append(name)
    if older:
        raise LockRegressionError(sorted(older))


def verify_lock() -> None:
    check_lock(
        capture("git", "show", "origin/main:flake.lock"),
        Path("flake.lock").read_text(encoding="utf-8"),
    )


def resolve(path: str) -> list[str]:
    if path == "flake.lock":
        capture("git", "checkout", "--theirs", "--", "flake.lock")
        verify_lock()
        return [path]
    return keep_newer_version(path)


def conflicts() -> list[str]:
    return capture_text("git", "diff", "--name-only", "--diff-filter=U").splitlines()


def rebase_onto_main() -> None:
    if try_run("git", "rebase", "origin/main"):
        return
    while True:
        files = conflicts()
        if not files:
            raise RebaseStalledError("stopped with nothing to resolve")
        for path in files:
            for staged in resolve(path):
                capture("git", "add", staged)
        if try_run("git", "-c", "core.editor=true", "rebase", "--continue"):
            return
        if not conflicts():
            raise RebaseStalledError("did not advance")
