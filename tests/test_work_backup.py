import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WB = os.path.join(ROOT, "bin", "mac-backup")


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

    def test_manifest_only(self):
        write(os.path.join(self.work, "Projects/YouTube/series/example.mp4"))
        self.assertEqual(run(["list"], self.work, self.cloud).stdout, "repos.yaml\n")
        self.assertEqual(run(["push"], self.work, self.cloud).returncode, 0)
        self.assertEqual(os.listdir(self.cloud), ["repos.yaml"])
        for name in ("Finance/test", "Unpublished Videos/test.mp4", "Work/Archive/old"):
            write(os.path.join(self.cloud, name))
        self.assertEqual(run(["push"], self.work, self.cloud).returncode, 0)
        self.assertEqual(run(["pull"], self.new, self.cloud).returncode, 0)
        self.assertEqual(os.listdir(self.new), ["repos.yaml"])
        self.assertEqual(run(["status"], self.new, self.cloud).returncode, 0)
        self.assertTrue(os.path.exists(os.path.join(self.cloud, "Finance/test")))
        self.assertTrue(os.path.exists(os.path.join(self.cloud, "Unpublished Videos/test.mp4")))

    def test_changed_manifest_no_clobber(self):
        self.assertNotEqual(run(["status"], self.work, self.cloud).returncode, 0)
        self.assertEqual(run(["push"], self.work, self.cloud).returncode, 0)
        write(os.path.join(self.work, "repos.yaml"), "local change")
        self.assertNotEqual(run(["status"], self.work, self.cloud).returncode, 0)
        self.assertNotEqual(run(["pull"], self.work, self.cloud).returncode, 0)
        os.utime(os.path.join(self.work, "repos.yaml"), (1, 1))
        self.assertNotEqual(run(["push"], self.work, self.cloud).returncode, 0)
        self.assertNotEqual(run(["status"], self.work, self.cloud).returncode, 0)

    def test_missing_or_empty_manifest(self):
        self.assertNotEqual(run(["pull"], self.new, self.cloud).returncode, 0)
        write(os.path.join(self.work, "repos.yaml"), "")
        self.assertNotEqual(run(["push"], self.work, self.cloud).returncode, 0)
