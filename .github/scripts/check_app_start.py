#!/usr/bin/env python3

import argparse
import sys

from lib.app_start import start_app


def main(argv: list[str] | None = None) -> int:
    if argv is None:
        argv = sys.argv[1:]
    if "--" not in argv:
        print("command must follow --", file=sys.stderr)
        return 2
    split = argv.index("--")
    parser = argparse.ArgumentParser()
    parser.add_argument("--seconds", required=True, type=float)
    parser.add_argument("--fail-pattern")
    parsed = parser.parse_args(argv[:split])
    command = argv[split + 1 :]
    try:
        print(start_app(command, parsed.seconds, parsed.fail_pattern))
    except (RuntimeError, ValueError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
