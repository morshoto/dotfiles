import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts/apps"))
import disk_tmp


class CleanupTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve() / "tmp"
        self.root.mkdir()

    def run_cleanup(self, apply=True, repo=None, active=lambda: set()):
        return disk_tmp.cleanup(self.root, 3600, apply, repo, active)

    def age(self):
        for path in self.root.rglob("*"):
            os.utime(path, (100, 100), follow_symlinks=False)

    def test_preview_and_protections(self):
        for name in ["old", "busy", "recent", "readonly", "project", "pipe"]:
            (self.root / name).mkdir()
        (self.root / "project/.git").mkdir()
        os.mkfifo(self.root / "pipe/socket")
        (self.root / "old/link").symlink_to(self.root / "busy")
        (self.root / "readonly/file").touch(mode=0o400)
        self.age()
        (self.root / "recent/new").touch()
        os.utime(self.root / "recent", (100, 100))
        self.run_cleanup(False)
        self.assertTrue((self.root / "old").exists())
        self.run_cleanup(active=lambda: {"busy"})
        self.assertEqual(sorted(p.name for p in self.root.iterdir()),
                         ["busy", "pipe", "project", "readonly", "recent"])

    def test_active_during_apply(self):
        (self.root / "old").touch()
        self.age()
        snapshots = iter([set(), {"old"}])
        self.run_cleanup(active=lambda: next(snapshots))
        self.assertTrue((self.root / "old").exists())

    def test_worktrees(self):
        repo = self.root.parent / "repo"
        def git(*args):
            subprocess.run(["git", "-C", str(repo), *args], check=True)
        repo.mkdir()
        git("init", "-q")
        git("-c", "user.name=test", "-c", "user.email=test@example.org",
            "commit", "--allow-empty", "-qm", "initial")
        for name in ["clean", "dirty", "locked", "unique"]:
            git("worktree", "add", "-q", "--detach", self.root / name)
        git("worktree", "lock", self.root / "locked")
        git("-C", self.root / "unique", "-c", "user.name=test", "-c",
            "user.email=test@example.org", "commit", "--allow-empty", "-qm", "unique")
        (self.root / "dirty/untracked").touch()
        self.age()
        self.run_cleanup()
        self.assertTrue((self.root / "clean").exists())
        self.run_cleanup(repo=repo)
        self.assertEqual(sorted(p.name for p in self.root.iterdir()), ["dirty", "locked", "unique"])


if __name__ == "__main__":
    unittest.main()
