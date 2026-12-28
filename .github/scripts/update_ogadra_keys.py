#!/usr/bin/env python3

import json
import os
import subprocess
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

from lib.commands import capture, capture_text
from lib.errors import CommandError
from lib.github_api import REPO, gh_send
from lib.nar import (
    file_url,
    locked_nar_hash,
    nar_sri,
    public_key_fingerprints,
    replace_nar_hash,
    require_public_keys,
)
from lib.signing import push_signed

NODE = "ogadra-keys"
BRANCH = "keys/ogadra-keys"
COMMIT_MESSAGE = "chore(deps): update ogadra-keys narHash"
PR_TITLE = "chore(deps): update ogadra-keys"


def pr_body(fingerprints: list[str]) -> str:
    keys = "\n".join(f"- `{fingerprint}`" for fingerprint in fingerprints)
    return (
        "Updated the narHash of https://github.com/ogadra.keys in flake.lock.\n\n"
        "Merging this grants SSH access with every key below. "
        "Check each fingerprint against the keys you expect before merging.\n\n"
        f"{keys}\n"
    )


def main() -> None:
    if os.environ["GITHUB_ACTIONS"] != "true":
        raise RuntimeError("update_ogadra_keys runs in GitHub Actions")
    main_lock = Path("flake.lock").read_text()
    contents = fetch_keys(file_url(main_lock, NODE))
    new_hash = nar_sri(contents)
    body = pr_body(public_key_fingerprints(contents))
    current = locked_nar_hash(main_lock, NODE)
    if current == new_hash:
        close_open(BRANCH)
        print(f"{NODE} matches {new_hash}")
        return
    existing = branch_lock(BRANCH)
    if existing is not None and same_update(main_lock, existing, new_hash):
        ensure_pr(BRANCH, body)
        print(f"{BRANCH} already has {new_hash}")
        return
    publish(replace_nar_hash(main_lock, NODE, new_hash))
    ensure_pr(BRANCH, body)
    print(f"{NODE} {current} -> {new_hash}")


def fetch_keys(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"Accept": "text/plain"})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            contents: bytes = response.read()
    except urllib.error.URLError as error:
        raise RuntimeError(f"fetch failed: {url}") from error
    require_public_keys(contents)
    return contents


def same_update(main_lock: str, branch_lock_text: str, new_hash: str) -> bool:
    if locked_nar_hash(branch_lock_text, NODE) != new_hash:
        return False
    updated = json.loads(replace_nar_hash(main_lock, NODE, new_hash))
    return bool(json.loads(branch_lock_text) == updated)


def branch_lock(branch: str) -> str | None:
    if remote_sha(branch) is None:
        return None
    capture("git", "fetch", "--quiet", "origin", branch)
    return capture_text("git", "show", f"origin/{branch}:flake.lock")


def publish(lock_text: str) -> None:
    os.environ["GIT_AUTHOR_NAME"] = "renovate-ogadra[bot]"
    os.environ["GIT_AUTHOR_EMAIL"] = "313657277+renovate-ogadra[bot]@users.noreply.github.com"
    os.environ["GIT_COMMITTER_NAME"] = "renovate-ogadra[bot]"
    os.environ["GIT_COMMITTER_EMAIL"] = "313657277+renovate-ogadra[bot]@users.noreply.github.com"
    if remote_sha(BRANCH) is None:
        main_sha = capture_text("git", "rev-parse", "origin/main").strip()
        gh_send("POST", "git/refs", {"ref": f"refs/heads/{BRANCH}", "sha": main_sha})
    capture("git", "fetch", "--quiet", "origin", BRANCH)
    capture("git", "checkout", "--quiet", "-B", BRANCH, "origin/main")
    Path("flake.lock").write_text(lock_text)
    capture("git", "add", "--", "flake.lock")
    capture("git", "commit", "--quiet", "-m", COMMIT_MESSAGE)
    push_signed(BRANCH)


def remote_sha(branch: str) -> str | None:
    result = subprocess.run(
        ["gh", "api", f"repos/{REPO}/git/refs/heads/{branch}", "--jq", ".object.sha"],
        capture_output=True,
        check=False,
    )
    if result.returncode == 0:
        sha = result.stdout.decode().strip()
        if sha == "":
            raise ValueError(f"{branch} has no sha")
        return sha
    if "HTTP 404" in (result.stderr.decode() + result.stdout.decode()):
        return None
    raise CommandError(("gh", "api", f"git/refs/heads/{branch}"))


def open_numbers(branch: str) -> list[int]:
    listing = capture(
        "gh",
        "pr",
        "list",
        "--repo",
        REPO,
        "--head",
        head_filter(branch),
        "--state",
        "open",
        "--json",
        "number",
    )
    pull_requests: list[dict[str, Any]] = json.loads(listing)
    return [int(pull_request["number"]) for pull_request in pull_requests]


def head_filter(branch: str) -> str:
    owner, separator, name = REPO.partition("/")
    if separator == "" or owner == "" or name == "":
        raise ValueError(f"REPO is not owner/name: {REPO}")
    return f"{owner}:{branch}"


def ensure_pr(branch: str, body: str) -> None:
    numbers = open_numbers(branch)
    if numbers:
        for number in numbers:
            capture("gh", "pr", "edit", str(number), "--repo", REPO, "--body", body)
        return
    capture(
        "gh",
        "pr",
        "create",
        "--repo",
        REPO,
        "--base",
        "main",
        "--head",
        branch,
        "--title",
        PR_TITLE,
        "--body",
        body,
    )


def close_open(branch: str) -> None:
    for number in open_numbers(branch):
        capture(
            "gh",
            "pr",
            "close",
            str(number),
            "--repo",
            REPO,
            "--comment",
            "The GitHub keys match main.",
            "--delete-branch",
        )
        print(f"closed #{number}")


if __name__ == "__main__":
    main()
