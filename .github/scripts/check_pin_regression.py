#!/usr/bin/env python3

import sys
from pathlib import Path

from lib.pins import exact_pins, regressions


def main() -> None:
    base = Path(sys.argv[1]).read_text(encoding="utf-8")
    head = Path(sys.argv[2]).read_text(encoding="utf-8")
    found = regressions(exact_pins(base), exact_pins(head))
    for item in found:
        print(item, file=sys.stderr)
    if found:
        sys.exit(1)


if __name__ == "__main__":
    main()
