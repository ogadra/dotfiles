import re
import tomllib
from typing import Any

RELEASE = re.compile(r"\d+(?:\.\d+)*")
EXACT = re.compile(r"([A-Za-z0-9_.-]+)(?:\[[^\]]+\])?==(\S+)")


def release(raw: str) -> tuple[int, ...]:
    if RELEASE.fullmatch(raw) is None:
        raise ValueError(f"exact pin is not a release version: {raw}")
    return tuple(int(part) for part in raw.split("."))


def older(left: tuple[int, ...], right: tuple[int, ...]) -> bool:
    width = max(len(left), len(right))
    return left + (0,) * (width - len(left)) < right + (0,) * (width - len(right))


def dotted(version: tuple[int, ...]) -> str:
    return ".".join(str(part) for part in version)


def exact_pin(requirement: str) -> tuple[str, tuple[int, ...]] | None:
    body = requirement.split(";", 1)[0].strip()
    match = EXACT.fullmatch(body)
    if match is None:
        if "==" in body:
            raise ValueError(f"unparsed exact pin: {requirement}")
        return None
    return match.group(1), release(match.group(2))


def pins_in(section: str, requirements: object) -> dict[tuple[str, str], tuple[int, ...]]:
    if not isinstance(requirements, list):
        raise ValueError(f"{section} is not a list of requirements")
    found: dict[tuple[str, str], tuple[int, ...]] = {}
    for requirement in requirements:
        if not isinstance(requirement, str):
            raise ValueError(f"{section} is not a list of requirements")
        pin = exact_pin(requirement)
        if pin is not None:
            found[(section, pin[0])] = pin[1]
    return found


def table(data: dict[str, Any], key: str) -> dict[str, Any]:
    value = data.get(key, {})
    if not isinstance(value, dict):
        raise ValueError(f"{key} is not a table")
    return value


def exact_pins(text: str) -> dict[tuple[str, str], tuple[int, ...]]:
    data: dict[str, Any] = tomllib.loads(text)
    project = table(data, "project")
    found: dict[tuple[str, str], tuple[int, ...]] = {}
    if "dependencies" in project:
        found.update(pins_in("project.dependencies", project["dependencies"]))
    for extra, requirements in table(project, "optional-dependencies").items():
        found.update(pins_in(f"project.optional-dependencies.{extra}", requirements))
    for group, requirements in table(data, "dependency-groups").items():
        found.update(pins_in(f"dependency-groups.{group}", requirements))
    return found


def regressions(
    base: dict[tuple[str, str], tuple[int, ...]],
    head: dict[tuple[str, str], tuple[int, ...]],
) -> list[str]:
    found: list[str] = []
    for key, base_version in base.items():
        head_version = head.get(key)
        if head_version is not None and older(head_version, base_version):
            section, name = key
            found.append(f"{section} {name} {dotted(base_version)} -> {dotted(head_version)}")
    return sorted(found)
