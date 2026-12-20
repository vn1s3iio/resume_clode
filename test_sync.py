import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import sync_folders as s


class TestSync(unittest.TestCase):
    def test_git(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            cfg = root / "cfg"
            cfg.mkdir()
            source = root / "src"
            source.mkdir()
            (source / ".env").write_text("exclude")
            (source / "中文 a").write_text("1")
            other = source / "keep"
            other.write_text("2")
            repo = root / "test.git"
            subprocess.check_call(["git", "init", "--bare", "-q", str(repo)])
            config = root / "gitconfig"
            config.write_text(f'[url "{root.as_uri()}/"]\n insteadOf = https://github.com/example/\n')
            c = dict(name="one", source=str(source), repo="example/test", dest="docs",
                     branch="main", at="20:00", exclude=[], delete=False)
            with patch.object(s, "ROOT", cfg), patch.dict(os.environ, {"GIT_CONFIG_GLOBAL": str(config)}):
                self.assertEqual(s.sync(c), "2 files, 2 changes")
                self.assertEqual(s.sync(c), "2 files, 0 changes")
                other.unlink()
                self.assertEqual(s.sync(c), "1 files, 0 changes")
                b = dict(c, name="two", dest="nested/two", delete=True)
                other.write_text("3")
                s.sync(b)
                other.unlink()
                self.assertEqual(s.sync(b), "1 files, 1 changes")
                names = subprocess.check_output(["git", "ls-tree", "-rz", "--name-only", "main"], cwd=repo)
                self.assertEqual(names.decode().split(chr(0))[:-1], ["docs/keep", "docs/中文 a", "nested/two/中文 a"])
                (source / "中文 a").unlink()
                with self.assertRaises(ValueError):
                    s.sync(b)

    def test_schedule(self):
        self.assertEqual(s.schedule("SUN@18:00"), ["WEEKLY","/D","SUN","/ST","18:00"])
        self.assertEqual(s.schedule("2h"), ["HOURLY","/MO","2","/ST","00:00"])
        with self.assertRaises(ValueError):
            s.schedule("24:00")
        with tempfile.TemporaryDirectory() as d, patch.object(s, "ROOT", Path(d)), patch.object(subprocess, "run") as call:
            s.task(dict(name="one", at="09:30"), "install")
            self.assertIn("09:30", call.call_args.args[0])
            s.task(dict(name="one"), "pause")
            self.assertIn("/DISABLE", call.call_args.args[0])
