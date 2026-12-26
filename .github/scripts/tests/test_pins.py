import unittest

from lib.pins import exact_pins, regressions

BASE = """
[project]
dependencies = ["graphql-core==3.3.2", "tree-sitter>=0.27.0"]

[dependency-groups]
dev = ["mypy==2.5.0", "ruff==0.17.7"]
"""


class ExactPinsTest(unittest.TestCase):
    def test_reads_exact_pins_and_ignores_ranges(self) -> None:
        self.assertEqual(
            exact_pins(BASE),
            {
                ("project.dependencies", "graphql-core"): (3, 3, 2),
                ("dependency-groups.dev", "mypy"): (2, 5, 0),
                ("dependency-groups.dev", "ruff"): (0, 17, 7),
            },
        )

    def test_rejects_an_exact_pin_that_is_not_a_release(self) -> None:
        text = '[project]\ndependencies = ["graphql-core==3.3.2rc1"]\n'
        with self.assertRaises(ValueError):
            exact_pins(text)


class RegressionsTest(unittest.TestCase):
    def pins(self, mypy: str, ruff: str) -> dict[tuple[str, str], tuple[int, ...]]:
        text = BASE.replace("mypy==2.5.0", f"mypy=={mypy}").replace("ruff==0.17.7", f"ruff=={ruff}")
        return exact_pins(text)

    def test_reports_a_pin_that_moves_backwards(self) -> None:
        self.assertEqual(
            regressions(exact_pins(BASE), self.pins("2.4.1", "0.17.8")),
            ["dependency-groups.dev mypy 2.5.0 -> 2.4.1"],
        )

    def test_accepts_a_pin_that_moves_forwards(self) -> None:
        self.assertEqual(regressions(exact_pins(BASE), self.pins("2.5.0", "0.17.8")), [])

    def test_compares_release_numbers(self) -> None:
        self.assertEqual(
            regressions(self.pins("2.9.0", "0.17.7"), self.pins("2.10.0", "0.17.7")), []
        )

    def test_treats_a_trailing_zero_as_the_same_release(self) -> None:
        self.assertEqual(regressions(self.pins("2.5", "0.17.7"), self.pins("2.5.0", "0.17.7")), [])

    def test_ignores_a_pin_removed_on_the_head(self) -> None:
        head = '[project]\ndependencies = ["graphql-core==3.3.2"]\n'
        self.assertEqual(regressions(exact_pins(BASE), exact_pins(head)), [])


if __name__ == "__main__":
    unittest.main()
