import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
ITEMS = {i["id"]: i for i in json.loads((ROOT / "restore.catalog.json").read_text())["items"]}


class FreshMac(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        (self.home / "dotfiles").symlink_to(ROOT)
        self.env = dict(os.environ, HOME=str(self.home), PATH=f"{self.home}:/usr/bin:/bin:/usr/sbin")
        self.env["HERDR_BIN"] = str(self.home / "herdr")
        for name in ("claude", "lockshelf", "herdr"):
            stub = self.home / name
            stub.write_text('#!/bin/sh\necho "$*" >> "$HOME/calls"\n')
            stub.chmod(0o700)

    def invoke(self, *args):
        return subprocess.run(args, env=self.env, capture_output=True, text=True, check=True).stdout

    def test_markets_and_no_skills(self):
        self.assertFalse({"stow:claude", "claude-apply"} & ITEMS.keys())
        for script in ("herdr-skills", "ai-sync", "claude-plugins"):
            self.invoke(ROOT / "bin" / script)
        calls = (self.home / "calls").read_text().splitlines()
        self.assertEqual(calls, ["--skill"] + ["plugin marketplace add " + repo for repo in
            ("yogeshvar/mod-claude", "heygen-com/hyperframes", "lemomo-ai/lemo-opuscar")])
        self.assertFalse((self.home / ".claude").exists())
        self.assertNotIn("./install.sh", ITEMS["agent-hub"]["cmd"])

    def test_separate_recovery(self):
        key = self.home / ".config/vault/git-crypt.key"
        key.parent.mkdir(parents=True)
        key.write_text("fixture")
        for name in [".netrc", ".claude.json", ".claude/projects/demo/memory/a"]:
            p = self.home / name
            p.parent.mkdir(exist_ok=True, parents=True)
            p.write_text("fixture")
        script = ROOT / "bin/mac-secrets"
        paths = self.invoke(script, "paths")
        self.assertNotIn(".netrc", paths)
        self.assertNotIn(".claude", paths)
        self.invoke(script, "recover")
        self.invoke(script, "recover-work")
        first, second = (self.home / "calls").read_text().splitlines()
        self.assertNotIn(".netrc", first.split())
        self.assertNotIn(".claude", first)
        self.assertNotIn("Work", first.split())
        self.assertEqual(second, "restore Work")
        self.assertIn("repos", ITEMS["work-secrets"]["requires"])

    def test_seed_once(self):
        cmd = ITEMS["codex-preferences"]["cmd"]
        self.invoke("/bin/bash", "-c", cmd)
        config = self.home / ".codex/config.toml"
        self.assertIn("external-agent-import-sync-enabled = false", config.read_text())
        config.write_text("custom")
        self.invoke("/bin/bash", "-c", cmd)
        self.assertEqual(config.read_text(), "custom")

    def test_reference_repo_does_not_block(self):
        work = self.home / "Work"
        work.mkdir()
        manifest = work / "repos.yaml"
        manifest.write_text('repos:\n  - name: "private"\n    path: "private"\n    private-work: true\n    clone: true\n')
        script = ROOT / "bin/mac-repos"
        self.assertIn("pending_clones=0", self.invoke(script))
        (work / "other").mkdir()
        with manifest.open("a") as f:
            f.write('  - name: "other"\n    path: "other"\n    clone: true\n')
        self.assertIn("pending_clones=1", self.invoke(script))
