#!/usr/bin/env python3
"""Offline regression tests for the metadata-only model updater."""
import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True

spec = importlib.util.spec_from_file_location(
    "rime_updater", Path(__file__).with_name("update-rime-model.py")
)
updater = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updater)


class ModelUpdates(unittest.TestCase):
    def setUp(self):
        self.release = {
            "tag_name": "LTS",
            "draft": False,
            "assets": [{
                "name": updater.ASSET_NAME,
                "id": 12345,
                "state": "uploaded",
                "size": 42,
                "digest": "sha256:" + "01" * 32,
                "url": "https://untrusted.invalid/ignored",
            }],
        }
        self.source = 'before\n  wanxiangGrammar = pkgs.fetchurl {\n    hash = "old";\n  };\nafter\n'

    def test_pin_and_idempotence(self):
        asset_id, sri = updater.select_asset(self.release)
        result = updater.render(self.source, asset_id, sri)
        self.assertIn("/releases/assets/12345", result)
        self.assertIn("api.github.com/repos/amzxyz/rime-wanxiang-data/", result)
        self.assertNotIn("untrusted.invalid", result)
        self.assertTrue(result.startswith("before\n"))
        self.assertTrue(result.endswith("\nafter\n"))
        self.assertEqual(updater.render(result, asset_id, sri), result)
        self.assertEqual(sri, "sha256-AQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=")

    def test_bad_metadata_is_rejected(self):
        mutations = [
            ("id", True), ("id", 0), ("state", "new"), ("size", 0),
            ("digest", None), ("digest", "sha256:incomplete"),
        ]
        for field, value in mutations:
            with self.subTest(field=field, value=value):
                release = copy.deepcopy(self.release)
                release["assets"][0][field] = value
                with self.assertRaises(ValueError):
                    updater.select_asset(release)

    def test_ambiguous_and_draft_releases_are_rejected(self):
        for release in [
            {**self.release, "assets": []},
            {**self.release, "assets": self.release["assets"] * 2},
            {**self.release, "draft": True},
            {**self.release, "tag_name": "other"},
        ]:
            with self.assertRaises(ValueError):
                updater.select_asset(release)

    def test_missing_or_duplicate_blocks_are_rejected(self):
        for source in ["unrelated content", self.source * 2]:
            with self.assertRaises(ValueError):
                updater.render(source, 12345, "sha256-test")

    def test_cli_check_update_and_invalid_metadata(self):
        with tempfile.TemporaryDirectory() as tmp:
            target = Path(tmp, "fcitx5.nix")
            metadata = Path(tmp, "release.json")
            target.write_text(self.source)
            metadata.write_text(json.dumps(self.release))
            command = [
                sys.executable, str(Path(updater.__file__)),
                "--file", str(target), "--metadata", str(metadata),
            ]
            env = dict(os.environ)
            env.pop("GITHUB_OUTPUT", None)
            check = subprocess.run(command + ["--check"], env=env, capture_output=True)
            self.assertEqual(check.returncode, 1)
            self.assertEqual(target.read_text(), self.source)
            subprocess.run(command, env=env, check=True, capture_output=True)
            updated = target.read_text()
            self.assertIn("/releases/assets/12345", updated)
            subprocess.run(command + ["--check"], env=env, check=True, capture_output=True)
            invalid = copy.deepcopy(self.release)
            invalid["assets"][0]["digest"] = None
            metadata.write_text(json.dumps(invalid))
            result = subprocess.run(command, env=env, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(target.read_text(), updated)


if __name__ == "__main__":
    unittest.main()
