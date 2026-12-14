"""Launcher workflow tests using disposable real Git histories and mocked builds."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ldw_oneclick as app


class OneClick(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        root = Path(self.tmp.name)
        self.remote = root / "remote"
        self.repo = root / "source"
        self.work = root / "workspace"
        self.work.mkdir()
        self.seed = root / "old"
        self.remote.mkdir()
        self.git(self.remote, "init", "-q", "-b", app.BRANCH)
        self.git(self.remote, "config", "user.email", "test@example.invalid")
        self.git(self.remote, "config", "user.name", "Test")
        (self.remote / "file.txt").write_text("original")
        self.git(self.remote, "add", ".")
        self.git(self.remote, "commit", "-qm", "original")
        self.git(root, "clone", "-q", str(self.remote), str(self.repo))
        self.git(self.repo, "switch", "--detach", "HEAD")
        self.base = app.ldw.revision(self.repo, "HEAD")
        self.calls = []
        self.real_stage = app.ldw.toolchain.run_stage
        self.addCleanup(patch.stopall)
        patch.object(app.ldw, "identity").start()
        patch.object(app.ldw.toolchain, "run_stage", side_effect=self.stage).start()

    def git(self, repo, *args):
        return subprocess.check_output(["git", "-C", str(repo), *args])

    def stage(self, name, command, *args, **kwargs):
        if name in ("synchronize", "fast-forward"):
            return self.real_stage(name, command, *args, **kwargs)
        self.calls.append((name, command))

    def advance(self):
        (self.remote / "file.txt").write_text("updated")
        self.git(self.remote, "commit", "-qam", "update")
        return app.ldw.revision(self.remote, "HEAD")

    def test_first_review_syncs_without_new_workspace(self):
        target = self.advance()
        app.run(self.repo, self.work, self.seed)
        self.assertEqual(app.ldw.revision(self.repo, "HEAD"), target)
        self.assertEqual([name for name, _ in self.calls], ["review"])
        self.assertIn("--reuse-workspace", self.calls[0][1])
        self.assertIn(target, self.calls[0][1])

    def test_unchanged_backend_reused(self):
        (self.work / "state.json").write_text(json.dumps({"backend": self.base}))
        app.run(self.repo, self.work, self.seed)
        self.assertEqual([name for name, _ in self.calls], ["review"])

    def test_changed_backend_preserves_state_then_rebuilds(self):
        raw = json.dumps({"backend": self.base, "good": self.base}).encode()
        (self.work / "state.json").write_bytes(raw)
        self.advance()
        app.run(self.repo, self.work, self.seed)
        self.assertEqual((self.work / ("state-" + self.base + ".json")).read_bytes(), raw)
        self.assertEqual([name for name, _ in self.calls], ["rebuild", "review"])

    def test_dirty_checkout_refused(self):
        (self.repo / "file.txt").write_text("unpublished")
        with self.assertRaisesRegex(ValueError, "dirty"):
            app.run(self.repo, self.work, self.seed)
        self.assertEqual(self.calls, [])
        self.assertEqual((self.repo / "file.txt").read_text(), "unpublished")

    def test_unrelated_branch_refused(self):
        self.git(self.repo, "switch", "-c", "main")
        with self.assertRaisesRegex(ValueError, "unrelated local branch"):
            app.run(self.repo, self.work, self.seed)
        self.assertEqual(self.calls, [])

    def test_failed_rebuild_never_launches(self):
        (self.work / "state.json").write_text(json.dumps({"backend": self.base}))
        self.advance()
        previous = self.stage
        def fail(name, command, *args, **kwargs):
            previous(name, command, *args, **kwargs)
            if name == "rebuild":
                raise ValueError("compile failed")
        with patch.object(app.ldw.toolchain, "run_stage", side_effect=fail):
            with self.assertRaisesRegex(ValueError, "compile failed"):
                app.run(self.repo, self.work, self.seed)
        self.assertEqual([name for name, _ in self.calls], ["rebuild"])


if __name__ == "__main__":
    unittest.main()
