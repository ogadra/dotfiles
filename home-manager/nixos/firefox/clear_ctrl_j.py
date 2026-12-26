import configparser
import json
import sys
import tempfile
from pathlib import Path


def default_profile(root: Path) -> Path:
    ini = root / "profiles.ini"
    parser = configparser.RawConfigParser()
    parser.read(ini)
    for section in parser.sections():
        if not parser.has_option(section, "Default") or parser.get(section, "Default") != "1":
            continue
        path = Path(parser.get(section, "Path"))
        if parser.get(section, "IsRelative") == "1":
            return root / path
        return path
    raise SystemExit(f"{ini} has no default profile")


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: clear_ctrl_j.py <firefox-config-dir>")
    profile = default_profile(Path(sys.argv[1]))
    keys = profile / "customKeys.json"
    profile.mkdir(parents=True, exist_ok=True)
    data = json.loads(keys.read_text()) if keys.is_file() else {}
    data["key_search2"] = {}
    with tempfile.NamedTemporaryFile("w", dir=profile, delete=False) as output:
        json.dump(data, output, indent=2)
        output.write("\n")
        temporary = Path(output.name)
    temporary.replace(keys)


if __name__ == "__main__":
    main()
