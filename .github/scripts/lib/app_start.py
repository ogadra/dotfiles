import os
import re
import signal
import subprocess
import threading
import time
from collections.abc import Sequence
from dataclasses import dataclass


@dataclass(frozen=True)
class AppStart:
    ok: bool
    reason: str
    output: str


def start_app(
    command: Sequence[str],
    *,
    seconds: float,
    fail_pattern: str | None = None,
) -> AppStart:
    if seconds <= 0:
        raise ValueError("seconds must be positive")
    if not command:
        raise ValueError("command must not be empty")
    compiled = re.compile(fail_pattern) if fail_pattern else None
    proc = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        start_new_session=True,
        text=True,
        errors="replace",
    )
    lines: list[str] = []
    matched = threading.Event()

    def read_output() -> None:
        assert proc.stdout is not None
        for line in proc.stdout:
            lines.append(line)
            if compiled is not None and compiled.search(line):
                matched.set()

    reader = threading.Thread(target=read_output, daemon=True)
    reader.start()
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if matched.is_set() or proc.poll() is not None:
            break
        time.sleep(0.05)
    exited = proc.poll()
    _stop(proc)
    reader.join(timeout=5)
    if proc.stdout is not None:
        proc.stdout.close()
    output = "".join(lines)
    if compiled is not None and compiled.search(output):
        return AppStart(False, f"output matched {fail_pattern}", output)
    if exited is not None:
        return AppStart(False, f"exited {exited}", output)
    return AppStart(True, "still running", output)


def _stop(proc: subprocess.Popen[str]) -> None:
    if proc.poll() is not None:
        proc.wait(timeout=5)
        return
    try:
        os.killpg(proc.pid, signal.SIGTERM)
    except ProcessLookupError:
        return
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            return
        proc.wait(timeout=5)
