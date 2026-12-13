"""Exercise the editor templates only in a temporary project."""
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest


TEMPLATES = Path(__file__).resolve().parents[1] / "assets" / "env"
switch = runpy.run_path(str(TEMPLATES / "update-r-settings.py"))["switch"]


class EditorSettingsTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="pixi settings ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.bin = self.root / ".pixi" / "envs" / "stats" / "bin"
        self.bin.mkdir(parents=True)
        (self.bin / "R").touch(mode=0o755)
        self.settings = self.root / ".vscode" / "settings.json"

    def test_only_requested_keys_and_repeated_switch(self):
        switch(self.root, "stats", False)
        before = self.settings.read_bytes()
        fields = json.loads(before)
        self.assertEqual(set(fields), {"r.rpath.linux", "r.rterm.linux"})
        self.assertEqual(fields["r.rpath.linux"], "${workspaceFolder}/.pixi/envs/stats/bin/R")
        switch(self.root, "stats", False)
        self.assertEqual(self.settings.read_bytes(), before)

    def test_preserves_jsonc_and_updates_nested_values(self):
        (self.bin / "python").touch(mode=0o755)
        self.settings.parent.mkdir()
        source = r'''{
    // Keep URLs, trailing commas, quotes and nested settings
    "server": "https://example.test/\"/*text*/,}",
    "r.rpath.linux": "old", /* path */
    "[r]": {"editor.formatOnSave": false,},
    "r.env": {"EXTRA": "keep", "RETICULATE_PYTHON": "old",},
    "python.terminal.activateEnvironment": true, // keep
}'''
        self.settings.write_bytes(source.replace("\n", "\r\n").encode("utf-8-sig"))
        switch(self.root, "stats", False)
        first = self.settings.read_bytes()
        self.assertIn(b'"RETICULATE_PYTHON": "old"', first)
        self.assertIn(b'"python.terminal.activateEnvironment": true,', first)
        switch(self.root, "stats", True)
        updated = self.settings.read_bytes()
        self.assertTrue(updated.startswith(b"\xef\xbb\xbf{\r\n"))
        self.assertIn(source.splitlines()[2].encode(), updated)
        self.assertIn(b'/* path */', updated)
        self.assertIn(b'"[r]": {"editor.formatOnSave": false,}', updated)
        self.assertIn(b'"EXTRA": "keep"', updated)
        self.assertIn(b'/stats/bin/python",}', updated)
        self.assertIn(b'"python.terminal.activateEnvironment": false, // keep', updated)
        switch(self.root, "stats", True)
        self.assertEqual(self.settings.read_bytes(), updated)

    def test_rejects_missing_interpreters_before_creating_settings(self):
        for name, reticulate in [("default", False), ("../stats", False), ("stats", True)]:
            with self.subTest(name=name), self.assertRaises(ValueError):
                switch(self.root, name, reticulate)
            self.assertFalse(self.settings.parent.exists())

    def test_unsafe_merge_leaves_file_intact(self):
        self.settings.parent.mkdir()
        (self.bin / "python").touch(mode=0o755)
        for text in ('[]', '{,}', '{/*', '{"k": 1, "k": 2}', '{"r.env": null}', '{"r.rpath.linux": {}}'):
            self.settings.write_bytes(text.encode())
            with self.subTest(text=text), self.assertRaises(ValueError):
                switch(self.root, "stats", True)
            self.assertEqual(self.settings.read_bytes(), text.encode())

    @unittest.skipUnless(os.name == "posix" and shutil.which("bash"), "requires POSIX Bash")
    def test_launchers_and_symlink_protection(self):
        scripts = shutil.copytree(TEMPLATES, self.root / "env")
        for script in ("setup-vscode.sh", "use-r-env.sh"):
            subprocess.run(["bash", "-n", str(scripts / script)], check=True)
        subprocess.run(["bash", str(scripts / "setup-vscode.sh"), "stats"], check=True)
        self.assertIn("/stats/bin/R", json.loads(self.settings.read_bytes())["r.rterm.linux"])
        target = self.settings.rename(self.root / "other.json")
        self.settings.symlink_to(target)
        with self.assertRaises(ValueError):
            switch(self.root, "stats", False)
