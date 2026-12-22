import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

BIN = Path(__file__).resolve().parents[1] / "bin"


class TeamTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)
        env = patch.dict(os.environ, HOME=temp.name)
        env.start()
        self.addCleanup(env.stop)

    def ai(self, *args):
        return subprocess.check_output([BIN / "ai", *args], text=True)

    def test_lazy_codex(self):
        doctor = runpy.run_path(str(BIN / "ai"))["doctor"]
        with patch.dict(doctor.__globals__, root=BIN.parent), \
                patch("shutil.which", side_effect=lambda name: name != "codex"), \
                patch.dict(doctor.__globals__, codex_via_nvm=lambda: True), \
                patch("builtins.print") as output:
            doctor()
            output.assert_any_call("OK  ", "codex")

    def test_switch(self):
        for mode, size in [(None, 4), ("off", 3), ("on", 4)]:
            if mode:
                self.ai("grok-b", mode)
            self.assertIn("off" if size == 3 else "on", self.ai("grok-b"))
            team = runpy.run_path(str(BIN / "herdr-team"))
            calls = []
            def fake(*args):
                if args[:2] == ("workspace", "create"):
                    return {"root_pane": {"pane_id": "p0"}}
                if args[:2] == ("pane", "split"):
                    calls.append(args)
                    return {"pane": {"pane_id": f"p{len(calls)}"}}
            with patch.dict(team["build"].__globals__, herdr=fake, start=lambda pane, name: name):
                self.assertEqual(len(team["build"]("/demo")), size)
                self.assertEqual(len(calls), size - 1)
            usage = runpy.run_path(str(BIN / "agent-usage"))
            with patch.dict(usage["collect"].__globals__, load_grok=lambda name, now: {},
                            load_claude=lambda now: {}, load_claude_work=lambda now: {}, load_codex=lambda now: {}):
                self.assertEqual(set(usage["collect"]()), set(team["AGENTS"]) | {"claude-sit"})
            build = runpy.run_path(str(BIN / "buildme"))
            self.assertEqual("grok-b" in build["GROKS"], size == 4)
            if size == 3:
                for cmd in ([BIN / "grok-b"], [BIN / "herdr-open", "grok-b"]):
                    self.assertIn("Grok B is off", subprocess.run(cmd, capture_output=True, text=True).stderr)

    def test_resume(self):
        folder = self.home / "Documents/Obsidian Vault/AI/Active/demo"
        folder.mkdir(parents=True)
        (folder / "open.md").write_text("---\nstatus: in progress\n---\nNext step")
        (folder / "done.md").write_text("---\nstatus: done\n---\nClosed")
        self.assertEqual(self.ai("count").strip(), "1")
        self.assertIn("Next step", self.ai("resume", "Demo"))
