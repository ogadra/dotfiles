import subprocess
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
DETECT_LANG = SCRIPTS / "detect-lang.pl"


class DetectLangTest(unittest.TestCase):
    def detect(self, text: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["perl", str(DETECT_LANG)],
            input=text,
            capture_output=True,
            text=True,
            check=False,
        )

    def assert_lang(self, text: str, lang: str) -> None:
        result = self.detect(text)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, lang)

    def test_english_line_quoting_a_japanese_word_is_english(self) -> None:
        self.assert_lang('Rewrite the "結果" section to match the library order.\n', "en")

    def test_english_reply_with_a_japanese_word_in_a_bullet_is_english(self) -> None:
        self.assert_lang(
            "I made the skill change. The push is on hold until the design docs are updated.\n"
            '- **"結果" section in all three docs:** '
            "rewrite it to the order v1.0.0 actually checks.\n",
            "en",
        )

    def test_japanese_reply_with_code_identifiers_is_japanese(self) -> None:
        self.assert_lang(
            "PHPStan と lint は通っています。"
            "`AuditResult::markFailure(request())` を入れました。\n",
            "ja",
        )

    def test_japanese_line_quoting_an_english_phrase_is_japanese(self) -> None:
        self.assert_lang(
            "エラーは「No principal matched for this key」と出て、署名の検証に失敗しました。\n",
            "ja",
        )

    def test_japanese_without_english_is_japanese(self) -> None:
        self.assert_lang("PRを作りました。\n", "ja")

    def test_english_without_japanese_is_english(self) -> None:
        self.assert_lang("The build passed on every profile.\n", "en")

    def test_text_mixing_japanese_and_english_lines_is_both(self) -> None:
        self.assert_lang("PRを作りました。\nThe build passed on every profile.\n", "ja en")

    def test_text_without_prose_fails(self) -> None:
        result = self.detect("v1.0.0\n")
        self.assertEqual(result.returncode, 1)
        self.assertIn("no Japanese or English prose to classify", result.stderr)


if __name__ == "__main__":
    unittest.main()
