import unittest
from typing import Any

import close_superseded_renovate_prs as superseded


def pull(
    number: int,
    created_at: str,
    checks: list[dict[str, Any]],
    state: str = "OPEN",
) -> dict[str, Any]:
    return {
        "number": number,
        "headRefName": "renovate/example",
        "createdAt": created_at,
        "isDraft": False,
        "mergeable": "MERGEABLE",
        "statusCheckRollup": checks,
        "state": state,
    }


def check_run(conclusion: str) -> dict[str, Any]:
    return {"__typename": "CheckRun", "conclusion": conclusion}


def freeze(state: str) -> dict[str, Any]:
    return {"__typename": "StatusContext", "context": "merge-freeze", "state": state}


class ReadyTest(unittest.TestCase):
    def test_green_ci_without_merge_freeze_is_not_ready(self) -> None:
        opened = pull(1, "2026-12-23T00:00:00Z", [check_run("SUCCESS")])
        self.assertFalse(superseded.is_ready(opened))

    def test_green_ci_with_merge_freeze_success_is_ready(self) -> None:
        opened = pull(1, "2026-12-20T00:00:00Z", [check_run("SUCCESS"), freeze("SUCCESS")])
        self.assertTrue(superseded.is_ready(opened))

    def test_pending_merge_freeze_is_not_ready(self) -> None:
        opened = pull(1, "2026-12-23T00:00:00Z", [check_run("SUCCESS"), freeze("PENDING")])
        self.assertFalse(superseded.is_ready(opened))

    def test_a_merged_pr_is_ready(self) -> None:
        merged = pull(1, "2026-12-01T00:00:00Z", [], state="MERGED")
        self.assertTrue(superseded.is_ready(merged))


class ThawedTest(unittest.TestCase):
    def test_success_on_merge_freeze_is_thawed(self) -> None:
        opened = pull(1, "2026-12-20T00:00:00Z", [freeze("SUCCESS")])
        self.assertTrue(superseded.is_thawed(opened))

    def test_missing_merge_freeze_is_not_thawed(self) -> None:
        opened = pull(1, "2026-12-23T00:00:00Z", [check_run("SUCCESS")])
        self.assertFalse(superseded.is_thawed(opened))


class NewestWinnerTest(unittest.TestCase):
    def test_a_frozen_newer_pr_does_not_replace_a_thawed_one(self) -> None:
        older = pull(1, "2026-12-01T00:00:00Z", [check_run("FAILURE"), freeze("SUCCESS")])
        newer = pull(2, "2026-12-23T00:00:00Z", [check_run("SUCCESS")])
        self.assertIs(superseded.newest_winner([older, newer]), older)

    def test_a_newer_thawed_pr_wins(self) -> None:
        older = pull(1, "2026-12-01T00:00:00Z", [freeze("SUCCESS")])
        newer = pull(2, "2026-12-20T00:00:00Z", [check_run("SUCCESS"), freeze("SUCCESS")])
        self.assertIs(superseded.newest_winner([older, newer]), newer)


if __name__ == "__main__":
    unittest.main()
