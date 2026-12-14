"""Compact build path allocation tests; no Windows compiler execution."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from ldw_buildpath import compact_directory, MARKER


class CompactBuild(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.work = Path(self.tmp.name) / "workspace with spaces"
        self.rev = "a" * 40
        self.compatible = lambda path: True

    def choose(self, rev=None, reserve=False, compatible=None):
        return compact_directory(self.work, rev or self.rev, compatible or self.compatible, reserve)

    def test_preflight_is_read_only(self):
        self.assertEqual(self.choose().name, "a" * 12)
        self.assertFalse(self.work.exists())

    def test_reservation_and_resume(self):
        path = self.choose(reserve=True)
        self.assertEqual((path / MARKER).read_text(), self.rev + "\n")
        self.assertEqual(self.choose(reserve=True), path)

    def test_prefix_collision_preserved(self):
        first = self.choose(reserve=True)
        second = self.choose("a" * 12 + "b" * 28, reserve=True)
        self.assertNotEqual(first, second)
        self.assertEqual((first / MARKER).read_text(), self.rev + "\n")

    def test_unowned_and_incompatible_slots_preserved(self):
        first = self.choose()
        first.mkdir(parents=True)
        second = self.choose(reserve=True)
        third = self.choose(reserve=True, compatible=lambda path: False)
        self.assertEqual(second.name, "a" * 12 + "-1")
        self.assertEqual(third.name, "a" * 12 + "-2")
        self.assertTrue(first.is_dir())

    def test_long_path_refused_before_write(self):
        self.work = self.work / ("x" * 100)
        with self.assertRaisesRegex(ValueError, "path preflight"):
            self.choose(reserve=True)
        self.assertFalse(self.work.exists())

    def test_invalid_revision_refused(self):
        with self.assertRaisesRegex(ValueError, "full Git revision"):
            self.choose("abc", reserve=True)


if __name__ == "__main__":
    unittest.main()
