import base64
import binascii
import hashlib
import json

SRI_PREFIX = "sha256-"


def nar_sri(contents: bytes) -> str:
    digest = hashlib.sha256(nar_bytes(contents)).digest()
    return SRI_PREFIX + base64.b64encode(digest).decode()


def nar_bytes(contents: bytes) -> bytes:
    parts = (
        b"nix-archive-1",
        b"(",
        b"type",
        b"regular",
        b"contents",
        contents,
        b")",
    )
    return b"".join(framed(part) for part in parts)


def framed(payload: bytes) -> bytes:
    padding = (8 - len(payload) % 8) % 8
    return len(payload).to_bytes(8, "little") + payload + b"\0" * padding


def require_public_keys(contents: bytes) -> None:
    lines = contents.decode().splitlines()
    if not lines:
        raise ValueError("ogadra-keys is empty")
    for line in lines:
        fields = line.split(" ")
        if (
            len(fields) < 2
            or fields[1] == ""
            or not fields[0].startswith(("ssh-", "ecdsa-", "sk-"))
        ):
            raise ValueError("ogadra-keys is not a list of public keys")
        try:
            base64.b64decode(fields[1], validate=True)
        except binascii.Error as error:
            raise ValueError("ogadra-keys is not a list of public keys") from error


def public_key_fingerprints(contents: bytes) -> list[str]:
    require_public_keys(contents)
    fingerprints = []
    for line in contents.decode().splitlines():
        fields = line.split(" ")
        digest = hashlib.sha256(base64.b64decode(fields[1])).digest()
        encoded = base64.b64encode(digest).decode().rstrip("=")
        fingerprints.append(f"SHA256:{encoded} {fields[0]}")
    return fingerprints


def file_url(lock_text: str, node: str) -> str:
    locked = json.loads(lock_text)["nodes"][node]["locked"]
    if locked["type"] != "file":
        raise ValueError(f"{node} is not a file input")
    url = locked["url"]
    if not isinstance(url, str) or url == "" or not url.startswith("https://"):
        raise ValueError(f"{node} url is not https")
    return url


def locked_nar_hash(lock_text: str, node: str) -> str:
    nar_hash = json.loads(lock_text)["nodes"][node]["locked"]["narHash"]
    if not isinstance(nar_hash, str):
        raise ValueError(f"{node} narHash is not a string")
    return nar_hash


def replace_nar_hash(lock_text: str, node: str, new_hash: str) -> str:
    require_sri(new_hash)
    current = locked_nar_hash(lock_text, node)
    if current == new_hash:
        return lock_text
    begin, end = object_span(lock_text, node)
    needle = f'"narHash": "{current}"'
    body = lock_text[begin:end]
    count = body.count(needle)
    if count != 1:
        raise ValueError(f"{node} narHash appears {count} times")
    replaced = (
        lock_text[:begin] + body.replace(needle, f'"narHash": "{new_hash}"', 1) + lock_text[end:]
    )
    before = json.loads(lock_text)
    after = json.loads(replaced)
    before["nodes"][node]["locked"]["narHash"] = new_hash
    if before != after:
        raise ValueError(f"{node} narHash replacement changed more than the hash")
    return replaced


def require_sri(value: str) -> None:
    encoded = value.removeprefix(SRI_PREFIX)
    if encoded == value:
        raise ValueError(f"narHash is not sha256: {value}")
    try:
        digest = base64.b64decode(encoded, validate=True)
    except binascii.Error as error:
        raise ValueError(f"narHash is not sha256: {value}") from error
    if len(digest) != 32:
        raise ValueError(f"narHash is not sha256: {value}")


def object_span(text: str, node: str) -> tuple[int, int]:
    marker = f'"{node}": {{'
    start = text.find(marker)
    if start < 0:
        raise KeyError(node)
    if text.find(marker, start + len(marker)) >= 0:
        raise ValueError(f"{node} is defined more than once")
    brace = start + len(marker) - 1
    depth = 0
    index = brace
    while index < len(text):
        char = text[index]
        if char == '"':
            index += 1
            while index < len(text):
                if text[index] == "\\":
                    index += 2
                    continue
                if text[index] == '"':
                    break
                index += 1
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return brace, index + 1
        index += 1
    raise ValueError(f"{node} object is unclosed")
