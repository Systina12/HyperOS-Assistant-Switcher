"""Exercise the module scripts with a local substitute for Android settings."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]

SETTINGS = r'''#!/bin/sh
[ "$1" != --user ] || shift 2
verb=$1
table=$2
file="$MOCK_SETTINGS/$table"

case "$verb" in
  get) if [ -f "$file" ]; then cat "$file"; else printf 'null\n'; fi ;;
  put) printf '%s\n' "$4" > "$file" ;;
  delete) rm -f "$file" ;;
  list)
    if [ -f "$file" ]; then
      case "$table" in
        system) key=long_press_power_key ;;
        global) key=power_button_long_press ;;
      esac
      printf '%s=%s\n' "$key" "$(cat "$file")"
    fi
    ;;
  *) exit 1 ;;
esac
'''


class ModuleTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.module = root / "module"
        shutil.copytree(ROOT / "module", self.module)
        self.state = root / "state"
        self.settings = root / "settings"
        self.settings.mkdir()
        (self.settings / "global").write_text("1\n", encoding="utf-8")
        bin_dir = root / "bin"
        bin_dir.mkdir()
        scripts = {
            "settings": SETTINGS,
            "id": "#!/bin/sh\nprintf '0\\n'\n",
            "getprop": "#!/bin/sh\nprintf '1\\n'\n",
        }
        for name, content in scripts.items():
            script = bin_dir / name
            script.write_text(content, encoding="utf-8")
            script.chmod(0o755)
        self.env = {
            **os.environ,
            "PATH": str(bin_dir) + os.pathsep + os.environ["PATH"],
            "MOCK_SETTINGS": str(self.settings),
            "HAS_STATE_DIR": str(self.state),
        }

    def invoke(self, script, *args):
        subprocess.run(
            ["sh", str(self.module / script), *args],
            env=self.env,
            check=True,
            capture_output=True,
        )

    def description(self):
        return next(
            line for line in (self.module / "module.prop").read_text(encoding="utf-8").splitlines()
            if line.startswith("description=")
        )

    def test_action_switches_both_ways(self):
        description = self.description()
        self.invoke("action.sh")
        self.assertEqual((self.settings / "system").read_text(), "launch_google_search\n")
        self.assertEqual((self.settings / "global").read_text(), "0\n")
        self.assertEqual(self.description(), description + " [当前状态：系统默认数字助理]")
        self.invoke("action.sh")
        self.assertFalse((self.settings / "system").exists())
        self.assertEqual((self.settings / "global").read_text(), "1\n")

        self.assertEqual(self.description(), description + " [当前状态：超级小爱]")

    def test_boot_reapplies_saved_mode_and_updates_description(self):
        description = self.description()
        self.state.mkdir()
        (self.state / "mode").write_text("assistant\n", encoding="utf-8")
        self.invoke("service.sh")
        self.assertEqual((self.settings / "system").read_text(), "launch_google_search\n")
        self.assertEqual((self.settings / "global").read_text(), "0\n")
        self.assertEqual(self.description(), description + " [当前状态：系统默认数字助理]")

    def test_uninstall_restores_the_original_values(self):
        (self.settings / "system").write_text("custom_assistant\n", encoding="utf-8")
        self.invoke("control.sh", "set", "assistant")
        self.invoke("uninstall.sh")
        self.assertEqual((self.settings / "system").read_text(), "custom_assistant\n")
        self.assertEqual((self.settings / "global").read_text(), "1\n")


class BuildTest(unittest.TestCase):
    def test_install_archive_has_module_entry_points(self):
        with tempfile.TemporaryDirectory() as output:
            subprocess.run(
                [sys.executable, str(ROOT / "tools/build.py"), "--output", output],
                check=True,
                capture_output=True,
            )
            with ZipFile(next(Path(output).glob("*.zip"))) as archive:
                self.assertIn("module.prop", archive.namelist())
                self.assertIn("action.sh", archive.namelist())
                self.assertIn("service.sh", archive.namelist())


if __name__ == "__main__":
    unittest.main()
