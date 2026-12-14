#!/usr/bin/env python3

import argparse
import sys

from lib.app_start import start_app


def main(argv: list[str] | None = None) -> int:
    raw = sys.argv[1:] if argv is None else argv
    if "--" not in raw:
        print("command is required after --", file=sys.stderr)
        return 2
    split = raw.index("--")
    parser = argparse.ArgumentParser()
    parser.add_argument("--seconds", type=float, required=True)
    parser.add_argument("--fail-pattern")
    args = parser.parse_args(raw[:split])
    command = raw[split + 1 :]
    if not command:
        print("command is required after --", file=sys.stderr)
        return 2
    result = start_app(command, seconds=args.seconds, fail_pattern=args.fail_pattern)
    if result.ok:
        return 0
    sys.stderr.write(result.output)
    if result.output and not result.output.endswith("\n"):
        sys.stderr.write("\n")
    print(result.reason, file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
