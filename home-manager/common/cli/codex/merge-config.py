import copy
import sys
import tempfile
from pathlib import Path

import tomlkit

managed_path, config_path = map(Path, sys.argv[1:])
config = tomlkit.parse(managed_path.read_text())
if config_path.exists():
    projects = tomlkit.parse(config_path.read_text()).get("projects")
    if projects is not None:
        config["projects"] = copy.deepcopy(projects)

with tempfile.NamedTemporaryFile(
    mode="w",
    encoding="utf-8",
    dir=config_path.parent,
    delete=False,
) as output:
    output.write(tomlkit.dumps(config))
    temporary = Path(output.name)
temporary.replace(config_path)
