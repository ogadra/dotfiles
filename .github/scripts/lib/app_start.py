import os
import signal
import subprocess
import threading
import time
from collections.abc import Mapping

_OUTPUT_LIMIT = 4000


def start_app(
    command: list[str],
    seconds: float,
    fail_pattern: str | None,
    env: Mapping[str, str] | None = None,
) -> str:
    if seconds <= 0:
        raise ValueError("seconds must be positive")
    if not command:
        raise ValueError("command is empty")
    if fail_pattern == "":
        raise ValueError("fail_pattern is empty")
    matched: list[str] = []
    captured: list[str] = []
    proc = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        start_new_session=True,
        env=None if env is None else dict(env),
    )
    thread = threading.Thread(
        target=_read_output,
        args=(proc, fail_pattern, matched, captured),
        daemon=True,
    )
    thread.start()
    try:
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline and not matched and proc.poll() is None:
            time.sleep(0.05)
        if matched:
            raise RuntimeError(f"matched {fail_pattern}: {matched[0].rstrip()}")
        code = proc.poll()
        if code is not None:
            thread.join(timeout=2)
            if matched:
                raise RuntimeError(f"matched {fail_pattern}: {matched[0].rstrip()}")
            raise _exit_error(code, captured)
        return "still running"
    finally:
        _terminate(proc)
        thread.join(timeout=2)
        if proc.stdout is not None:
            proc.stdout.close()


def _exit_error(code: int, captured: list[str]) -> RuntimeError:
    detail = "".join(captured).strip()
    if detail == "":
        return RuntimeError(f"exited {code}")
    return RuntimeError(f"exited {code}: {detail}")


def _read_output(
    proc: subprocess.Popen[str],
    fail_pattern: str | None,
    matched: list[str],
    captured: list[str],
) -> None:
    if proc.stdout is None:
        return
    kept = 0
    for line in proc.stdout:
        captured.append(line)
        kept += len(line)
        while kept > _OUTPUT_LIMIT and len(captured) > 1:
            kept -= len(captured[0])
            del captured[0]
        if kept > _OUTPUT_LIMIT:
            captured[0] = captured[0][kept - _OUTPUT_LIMIT :]
            kept = _OUTPUT_LIMIT
        if fail_pattern is not None and fail_pattern in line and not matched:
            matched.append(line)


def _terminate(proc: subprocess.Popen[str]) -> None:
    if proc.poll() is not None:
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
