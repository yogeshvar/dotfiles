import json
import os
from pathlib import Path
import runpy
import tempfile
import unittest
from unittest.mock import patch

BIN = Path(__file__).resolve().parents[1] / "bin"


class CodexNotes(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.path = self.home / ".codex/sessions/2026/12/15/rollout-demo.jsonl"
        self.path.parent.mkdir(parents=True)
        self.vault = self.home / "vault"
        self.m = runpy.run_path(str(BIN / "vault-chats"))["main"].__globals__
        self.m.update(HOME=self.home, VAULT=self.vault, CACHE=self.home / "cache",
                      STATE=self.home / "cache/state.json", CLIENT_DIRS=[])

    def event(self, kind, **payload):
        with self.path.open("a") as f:
            print(json.dumps(dict(timestamp="2026-12-15T15:00:00Z", type=kind, payload=payload)), file=f)

    def test_archive_and_resume(self):
        self.event("session_meta", source="vscode", id="demo", cwd=str(self.home / "demo"))
        self.event("event_msg", type="user_message", message="Hello a@example.com")
        self.event("response_item", type="function_call_output", output="excluded")
        self.event("response_item", type="message", role="assistant", phase="commentary",
                   content=[dict(type="output_text", text="excluded")])
        self.event("response_item", type="message", role="assistant",
                   content=[dict(type="output_text", text="Reply")])
        self.event("event_msg", type="task_complete")
        prompts = []
        def fake(prompt):
            prompts.append(prompt)
            return 0, "TITLE: Demo\nSHORT: Demo chat\n## Summary\nExample", ""
        self.m["haiku"] = fake
        with patch("sys.argv", ["vault-chats"]), patch("sys.stdout.reconfigure", create=True):
            self.m["main"]()
            self.assertFalse(prompts)
            os.utime(self.path, (1_797_343_200, 1_797_343_200))
            with patch("time.time", return_value=1_797_350_400):
                self.m["main"]()
                self.m["main"]()
                self.assertEqual(len(prompts), 1)
                self.assertIn("Reply", prompts[0])
                self.assertNotIn("excluded", prompts[0])
                self.assertNotIn("a@example.com", prompts[0])
                self.event("event_msg", type="user_message", message="Resume")
                self.event("event_msg", type="task_complete", last_agent_message="Finished")
                os.utime(self.path, (1_797_343_600, 1_797_343_600))
                self.m["main"]()
        self.assertIn("Finished", prompts[-1])
        notes = list(self.vault.glob("Chats/**/*.md"))
        self.assertEqual(len(notes), 1)
        self.assertIn("source: codex", notes[0].read_text())
        self.assertTrue((self.vault / "Projects/demo.md").exists())
        self.assertIn("codex", (self.vault / "Daily/2026-12-15.md").read_text())
        comic = runpy.run_path(str(BIN / "vault-comic"))
        comic["cn"].VAULT = self.vault
        day = comic["datetime"](2026, 12, 15).date()
        self.assertEqual(comic["day_summaries"](day), [])
        notes[0].write_text(notes[0].read_text().replace("source: codex", "source: grok"))
        self.assertEqual(comic["day_summaries"](day), ["Example"])

    def test_scripted(self):
        self.event("session_meta", source="exec", cwd="/demo", id="demo")
        self.assertTrue(self.m["read_codex"](self.path)["skip"])


if __name__ == "__main__":
    unittest.main()
