"""Focused tests of LDW cached-toolchain recovery; no compiler execution."""
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ldw_toolchain as tc


class ToolchainRecovery(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.qt = self.root / "Qt installation"
        conf = self.qt / "lib/cmake/Qt6/Qt6Config.cmake"
        conf.parent.mkdir(parents=True)
        conf.touch()
        self.seed = self.root / "old"
        self.work = self.root / "new"
        self.repo = self.root / "source"
        self.repo.mkdir()
        self.tools = self.root / "tools with spaces"
        self.tools.mkdir()
        self.binaries = {}
        for name in ("cmake", "g++", "ninja", "gcc"):
            file = self.tools / name
            file.touch()
            self.binaries[name] = str(file)
        self.old_cache = self.seed / "build" / "oldsha" / "CMakeCache.txt"
        self.old_cache.parent.mkdir(parents=True)
        (self.seed / "state.json").write_text(json.dumps({"backend": "oldsha", "qt_prefix": str(self.qt)}))
        self.values = {"CMAKE_COMMAND": self.binaries["cmake"], "CMAKE_GENERATOR": "Ninja",
                       "CMAKE_CXX_COMPILER": self.binaries["g++"], "CMAKE_C_COMPILER": self.binaries["gcc"],
                       "CMAKE_MAKE_PROGRAM": self.binaries["ninja"], "CMAKE_PREFIX_PATH": str(self.qt),
                       "CMAKE_HOME_DIRECTORY": str(self.repo)}
        self.write_cache(self.old_cache, self.values)

    @staticmethod
    def write_cache(path, values):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("\n".join(f"{k}:STRING={v}" for k, v in values.items()))

    def test_cache_discovery_without_path(self):
        with patch("shutil.which", return_value=None):
            result = tc.discover(self.work, None, reuse=self.seed)
        self.assertEqual(result["cmake"], self.binaries["cmake"])
        self.assertEqual(result["cxx"], self.binaries["g++"])
        self.assertEqual(result["make"], self.binaries["ninja"])
        self.assertIn(str(self.tools), tc.environment(result)["PATH"].split(os.pathsep))
        args = tc.configure_args(self.repo, self.work, result)
        self.assertEqual(args[0], self.binaries["cmake"])
        self.assertIn("-DCMAKE_CXX_COMPILER=" + self.binaries["g++"], args)
        self.assertIn("-DCMAKE_MAKE_PROGRAM=" + self.binaries["ninja"], args)

    def test_missing_cmake_named(self):
        Path(self.binaries["cmake"]).unlink()
        with patch("shutil.which", return_value=None), self.assertRaisesRegex(ValueError, "Missing CMake"):
            tc.discover(self.work, None, reuse=self.seed)

    def test_incompatible_failed_cache_preserved(self):
        result = tc.discover(self.work, None, reuse=self.seed)
        path = self.work / "build" / "newsha" / "CMakeCache.txt"
        self.write_cache(path, {**self.values, "CMAKE_GENERATOR": "NMake Makefiles"})
        before = path.read_bytes()
        self.assertEqual(tc.build_directory(self.work, "newsha", self.repo, result).name, "newsha-recovery-1")
        self.assertEqual(path.read_bytes(), before)

    def test_compatible_cache_resumed(self):
        result = tc.discover(self.work, None, reuse=self.seed)
        path = self.work / "build" / "newsha" / "CMakeCache.txt"
        self.write_cache(path, self.values)
        self.assertEqual(tc.build_directory(self.work, "newsha", self.repo, result), path.parent)

    def test_missing_seed_explained(self):
        with self.assertRaisesRegex(ValueError, "no successful state"):
            tc.discover(self.work, None, reuse=self.root / "absent")

    def test_stage_error_named(self):
        with patch("subprocess.run", side_effect=FileNotFoundError("not found")), self.assertRaisesRegex(ValueError, "configure: could not start"):
            tc.run_stage("configure", ["cmake"])


if __name__ == "__main__":
    unittest.main()
