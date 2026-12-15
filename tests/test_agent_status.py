import json
import os
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AS = os.path.join(ROOT, "bin", "agent-status")

USAGE = {"claude": {"status": "ok", "percent": 62.0, "email": "me@example.com",
                    "products": [{"label": "5h", "percent": 33.0, "resets_at": "2030-01-01T00:00:00+00:00"}]},
         "grok-a": {"status": "signed-out", "email": "a@example.com", "detail": "signed out - run grok-a"}}
NOW = time.time()
HUB = {"now": NOW, "agents": [{"name": "grok-a", "maxParallel": 1}, {"name": "claude", "maxParallel": 2}],
       "jobs": [{"id": "j%d" % i, "agent": "grok-a" if i % 2 else "claude", "state": "running" if i == 0 else "done",
                 "verdict": "running" if i == 0 else "committed", "task": "t", "started": NOW - 60 * i, "worktree": "/x"}
                for i in range(9)]}


class AgentStatusTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = self.tmp.name
        self.calls = os.path.join(t, "calls")
        usage = os.path.join(t, "usage"); hubstat = os.path.join(t, "hubstat.py")
        open(usage, "w").write("#!/bin/sh\necho x >> %s\ncat <<'J'\n%s\nJ\n" % (self.calls, json.dumps(USAGE)))
        os.chmod(usage, 0o755)
        open(hubstat, "w").write("import json\nprint(json.dumps(%r))\n" % HUB)
        self.env = dict(os.environ, HOME=t, AGENT_STATUS_USAGE_CMD=usage, AGENT_STATUS_HUBSTAT=hubstat)

    def tearDown(self):
        self.tmp.cleanup()

    def run_as(self, *args):
        r = subprocess.run([sys.executable, AS, *args], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def test_shape_and_no_email(self):
        out = self.run_as()
        self.assertNotIn("email", out)
        d = json.loads(out)
        self.assertEqual(d["usage"]["claude"]["percent"], 62.0)
        self.assertLessEqual(len(d["hub"]["jobs"]), 6)
        a = {x["name"]: x for x in d["hub"]["agents"]}
        self.assertEqual(a["claude"]["running"], 1)
        self.assertEqual(a["grok-a"]["slots"], 1)
        self.assertNotIn("worktree", d["hub"]["jobs"][0])

    def test_switch_and_widget_count(self):
        from pathlib import Path
        home = Path(self.env["HOME"])
        note = home / "Documents/Obsidian Vault/AI/Active/demo/work.md"
        note.parent.mkdir(parents=True)
        note.write_text("---\nstatus: open\n---\n")
        for enabled in (True, False):
            if not enabled:
                flag = home / ".config/ai-team/grok-b.disabled"
                flag.parent.mkdir(parents=True)
                flag.touch()
            snap = json.loads(subprocess.check_output([AS], env=self.env))
            self.assertEqual(snap["grok_b"], enabled)
            self.assertEqual(snap["checkpoints"], 1)

    def test_usage_cached(self):
        self.run_as(); self.run_as()
        self.assertEqual(len(open(self.calls).read().split()), 1)
        self.run_as("--fresh")
        self.assertEqual(len(open(self.calls).read().split()), 2)


if __name__ == "__main__":
    unittest.main()
