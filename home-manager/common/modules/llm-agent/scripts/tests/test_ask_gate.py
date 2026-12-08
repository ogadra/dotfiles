import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
ASK_GATE = SCRIPTS / "ask-gate.sh"
ORCHESTRATOR_FLAG = SCRIPTS / "orchestrator-flag.sh"
QUESTION = "PRを作りました。マージしますか?"


class AskGateTest(unittest.TestCase):
    def setUp(self) -> None:
        self.runtime = tempfile.TemporaryDirectory()
        self.addCleanup(self.runtime.cleanup)

    def env(self) -> dict[str, str]:
        return {
            **os.environ,
            "CLAUDE_CODE_SESSION_ATTENDED": "1",
            "XDG_RUNTIME_DIR": self.runtime.name,
        }

    def run_script(
        self, script: Path, args: list[str], stdin: str
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["bash", str(script), *args],
            input=stdin,
            env=self.env(),
            capture_output=True,
            text=True,
            check=False,
        )

    def flag_path(self, session_id: str) -> Path:
        return Path(self.run_script(ORCHESTRATOR_FLAG, [session_id], "").stdout.strip())

    def mark_orchestrator(self, session_id: str) -> None:
        flag = self.flag_path(session_id)
        flag.parent.mkdir(parents=True, exist_ok=True)
        flag.touch()

    def gate(self, session_id: str, message: str) -> subprocess.CompletedProcess[str]:
        payload = {"session_id": session_id, "last_assistant_message": message}
        return self.run_script(ASK_GATE, [], json.dumps(payload))

    def test_flag_path_lives_under_the_runtime_dir(self) -> None:
        flag = self.flag_path("abc-123")
        self.assertEqual(flag, Path(self.runtime.name) / "claude-orchestrator" / "abc-123")

    def test_flag_path_replaces_characters_outside_alnum_and_hyphen(self) -> None:
        self.assertEqual(self.flag_path("../a b").name, "___a_b")

    def test_orchestrator_session_is_told_to_drop_next_step_questions(self) -> None:
        self.mark_orchestrator("orch")
        result = self.gate("orch", QUESTION)
        self.assertEqual(result.returncode, 2)
        self.assertIn("delete it and end the turn on the report alone", result.stderr)

    def test_orchestrator_session_keeps_decisions_on_ask_user_question(self) -> None:
        self.mark_orchestrator("orch")
        result = self.gate("orch", QUESTION)
        self.assertIn("If it asks something the user must decide", result.stderr)
        self.assertIn("ask it with AskUserQuestion", result.stderr)

    def test_other_session_is_told_to_ask_with_ask_user_question(self) -> None:
        self.mark_orchestrator("orch")
        result = self.gate("other", QUESTION)
        self.assertEqual(result.returncode, 2)
        self.assertIn("Ask with AskUserQuestion instead", result.stderr)
        self.assertNotIn("orchestrator", result.stderr)

    def test_missing_session_id_gets_the_general_message(self) -> None:
        result = self.gate("", QUESTION)
        self.assertEqual(result.returncode, 2)
        self.assertNotIn("orchestrator", result.stderr)

    def test_reply_without_a_question_passes(self) -> None:
        self.mark_orchestrator("orch")
        result = self.gate("orch", "PRを作りました。")
        self.assertEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
