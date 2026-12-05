import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WB = os.path.join(ROOT, "bin", "work-backup")


def run(args, work, cloud):
    env = dict(os.environ, WORK_ROOT=work, WORK_BACKUP_DIR=cloud)
    return subprocess.run([WB, *args], env=env, capture_output=True, text=True)


def write(path, text="x"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


class WorkBackupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = self.tmp.name
        self.work, self.cloud, self.new = (os.path.join(t, n) for n in ("work", "cloud", "new"))
        write(os.path.join(self.work, "repos.yaml"), 'repos:\n  - name: "p"\n    path: "Projects/perch"\n')
        write(os.path.join(self.work, "Archive/old/a.txt"))
        write(os.path.join(self.work, "Archive/old/node_modules/junk.js"))
        write(os.path.join(self.work, "Projects/perch/IDEA.md"))
        write(os.path.join(self.work, "Projects/perch/src/app.swift"))   # repo content: not copied
        write(os.path.join(self.work, "Personal/finance/statement.pdf"))  # Lockshelf's job: not copied
        os.makedirs(os.path.join(self.work, "Projects/perch/.git"))

    def tearDown(self):
        self.tmp.cleanup()

    def test_push_copies_only_listed_paths(self):
        self.assertEqual(run(["push"], self.work, self.cloud).returncode, 0)
        has = lambda p: os.path.exists(os.path.join(self.cloud, p))
        self.assertTrue(has("repos.yaml") and has("Archive/old/a.txt") and has("Projects/perch/IDEA.md"))
        self.assertFalse(has("Archive/old/node_modules"))
        self.assertFalse(has("Projects/perch/src"))
        self.assertFalse(has("Personal"))

    def test_status_tracks_changes(self):
        self.assertNotEqual(run(["status"], self.work, self.cloud).returncode, 0)  # never pushed
        run(["push"], self.work, self.cloud)
        self.assertEqual(run(["status"], self.work, self.cloud).returncode, 0)
        stamp = os.path.join(self.cloud, ".last-push")
        os.utime(stamp, (1, 1))  # make the push look old
        self.assertNotEqual(run(["status"], self.work, self.cloud).returncode, 0)

    def test_pull_waits_for_repo_clone(self):
        run(["push"], self.work, self.cloud)
        r = run(["pull"], self.new, self.cloud)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue(os.path.exists(os.path.join(self.new, "Archive/old/a.txt")))
        self.assertFalse(os.path.exists(os.path.join(self.new, "Projects/perch")))  # clone would fail otherwise
        os.makedirs(os.path.join(self.new, "Projects/perch/.git"))
        run(["pull"], self.new, self.cloud)
        self.assertTrue(os.path.exists(os.path.join(self.new, "Projects/perch/IDEA.md")))


if __name__ == "__main__":
    unittest.main()
