import pathlib
import sys

source, rtk, output = map(pathlib.Path, sys.argv[1:])
text = source.read_text()
marker = "@RTK.md"
if marker not in text:
    raise SystemExit("AGENTS.md has no @RTK.md import")
output.write_text(text.replace(marker, rtk.read_text().rstrip("\n")))
