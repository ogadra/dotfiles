import unittest

from lib.nar import file_url, locked_nar_hash, nar_sri, replace_nar_hash, require_public_keys

KEYS = (
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG19J94cu0tvYkTU6em3jpglAMvyiQoTd7DbBc/UdNbW\n"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPxw/5uDPApkqLRlbTOB6hH/WdTwYnK195Cx0O7t5Rpt\n"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDuYTfoBo9cvfkixtvLx7sYVKca095VkflW8tFeOnCiB\n"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINtVprhLgx+3uSCuREmqxk3BmbX7oh0yJRQ8rnu5zoyk\n"
)
KEYS_HASH = "sha256-oIaR0brOzQf1lLMs+Xa2JaQIOeLAlU+rQ6JajZ5hx7E="
OTHER_HASH = "sha256-HMxPvn+E8xe2pPmMSAfY5wTMsLiTMo8adcwFCTZ0T9A="
EMPTY_HASH = "sha256-d6xi4mKdjkX2JFicDIv5niSzpyI0m/Hnm8GGAIU04kY="

LOCK = """\
{
  "nodes": {
    "ogadra-keys": {
      "flake": false,
      "original": {
        "note": "brace { inside a string",
        "type": "file",
        "url": "https://github.com/ogadra.keys"
      },
      "locked": {
        "narHash": "sha256-oIaR0brOzQf1lLMs+Xa2JaQIOeLAlU+rQ6JajZ5hx7E=",
        "type": "file",
        "url": "https://github.com/ogadra.keys"
      }
    },
    "other": {
      "locked": {
        "narHash": "sha256-HMxPvn+E8xe2pPmMSAfY5wTMsLiTMo8adcwFCTZ0T9A=",
        "type": "github"
      }
    }
  },
  "root": "root",
  "version": 7
}
"""


class NarSriTest(unittest.TestCase):
    def test_hashes_the_github_keys_as_a_nar(self) -> None:
        self.assertEqual(nar_sri(KEYS.encode()), KEYS_HASH)

    def test_hashes_an_empty_file_as_a_nar(self) -> None:
        self.assertEqual(nar_sri(b""), EMPTY_HASH)


class PublicKeysTest(unittest.TestCase):
    def test_accepts_openssh_public_keys(self) -> None:
        require_public_keys(KEYS.encode())
        require_public_keys(f"{KEYS.splitlines()[0]} laptop\n".encode())

    def test_rejects_anything_else(self) -> None:
        for contents in (b"", b"<html></html>\n", b"ssh-ed25519\n", b"ssh-ed25519 not-base64!!\n"):
            with self.assertRaises(ValueError):
                require_public_keys(contents)


class LockTextTest(unittest.TestCase):
    def test_reads_the_file_url(self) -> None:
        self.assertEqual(file_url(LOCK, "ogadra-keys"), "https://github.com/ogadra.keys")

    def test_rejects_a_node_that_is_not_a_file(self) -> None:
        with self.assertRaises(ValueError):
            file_url(LOCK, "other")

    def test_rejects_a_url_that_is_not_https(self) -> None:
        text = """
        {"nodes": {"ogadra-keys": {"locked": {"type": "file", "url": "http://github.com/ogadra.keys"}}}}
        """
        with self.assertRaises(ValueError):
            file_url(text, "ogadra-keys")

    def test_replaces_only_that_nodes_nar_hash(self) -> None:
        replaced = replace_nar_hash(LOCK, "ogadra-keys", OTHER_HASH)
        self.assertEqual(locked_nar_hash(replaced, "ogadra-keys"), OTHER_HASH)
        self.assertEqual(locked_nar_hash(replaced, "other"), OTHER_HASH)
        self.assertNotIn(KEYS_HASH, replaced)
        self.assertIn('"note": "brace { inside a string"', replaced)
        self.assertEqual(replaced.count(OTHER_HASH), 2)

    def test_leaves_the_text_unchanged_when_the_hash_matches(self) -> None:
        self.assertIs(replace_nar_hash(LOCK, "ogadra-keys", KEYS_HASH), LOCK)

    def test_rejects_a_hash_that_is_not_sha256_sri(self) -> None:
        with self.assertRaises(ValueError):
            replace_nar_hash(LOCK, "ogadra-keys", "sha256-aaaa")

    def test_rejects_a_node_defined_twice(self) -> None:
        node = (
            '"ogadra-keys": {"locked": {"narHash": "'
            + KEYS_HASH
            + '", "type": "file", "url": "https://github.com/ogadra.keys"}}'
        )
        duplicate = LOCK.replace('"root": "root"', node)
        with self.assertRaises(ValueError):
            replace_nar_hash(duplicate, "ogadra-keys", OTHER_HASH)


if __name__ == "__main__":
    unittest.main()
