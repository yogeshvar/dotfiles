import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "bin/work-env"
helpers = runpy.run_path(str(SCRIPT))


class WorkEnvTests(unittest.TestCase):
    def test_no_clobber_or_link(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            (root / ".env").write_bytes(b"keep")
            (root / "link").symlink_to(root)
            for name in (".env", "link/.env.local"):
                with self.assertRaises(SystemExit):
                    helpers["restore"](root, {"new/.env": b"x", name: b"different"})
                self.assertFalse((root / "new").exists())
            self.assertEqual((root / ".env").read_bytes(), b"keep")

    @unittest.skipUnless(shutil.which("age") and shutil.which("expect"), "needs age and expect")
    def test_age_round_trip_on_fixtures(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            src = root / "old/Work/demo project"
            src.mkdir(parents=True)
            for name in (".env", ".env.local", ".env.example", "other.txt"):
                (src / name).write_bytes(b"fixture\x00\n")
            env = dict(os.environ, SCRIPT=str(SCRIPT), TMPHOME=str(root))
            result = subprocess.run(["expect", "-c", """
                set timeout 8
                foreach {home action} {old backup new restore} {
                    set env(HOME) "$env(TMPHOME)/$home"
                    spawn $env(SCRIPT) $action "$env(TMPHOME)/fixture.age"
                    expect {
                        -nocase -re {passphrase[^:]*:} {send "test-fixture-only\\r"; exp_continue}
                        timeout {exit 2}
                        eof
                    }
                    if {[lindex [wait] 3] != 0} {exit 1}
                }
            """], env=env, capture_output=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stdout[-500:])
            dest = root / "new/Work/demo project"
            self.assertEqual(sorted(p.name for p in dest.iterdir()), [".env", ".env.local"])
            for file in dest.iterdir():
                self.assertEqual(file.read_bytes(), b"fixture\x00\n")
                self.assertEqual(file.stat().st_mode & 0o777, 0o600)
