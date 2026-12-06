"""Exercise depth-ctl's no-build contract and window placement."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


EWW_ROOT = Path(__file__).resolve().parents[1]

MOCK_EWW = r'''#!/usr/bin/env python3
import json, os, pathlib, sys
args = sys.argv[1:]
state = pathlib.Path(os.environ["MOCK_STATE"])
if "ping" in args:
    sys.exit(0)
if "active-windows" in args:
    sys.stdout.write(state.read_text() if state.exists() else "")
    sys.exit(0)
if "close" in args:
    state.write_text("")
    sys.exit(0)
if "open" in args:
    pathlib.Path(os.environ["MOCK_OPEN"]).write_text(json.dumps(args))
    state.write_text("depth-clock: depth-clock\n")
    sys.exit(0)
sys.exit(0)
'''

MOCK_NIRI = r'''#!/usr/bin/env python3
import json, sys
if sys.argv[1:] == ["msg", "-j", "focused-output"]:
    print(json.dumps({"name": "LVDS-1", "logical": {"width": 1366, "height": 768}}))
    sys.exit(0)
sys.exit(1)
'''

MOCK_BUILD = r'''#!/bin/sh
printf '%s\n' "$0" >> "$MOCK_BUILD_LOG"
exit 1
'''


class DepthCtlTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="depth contract ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

        self.eww = self.root / "eww"
        (self.eww / "script").mkdir(parents=True)
        (self.eww / "config").mkdir()
        shutil.copy2(EWW_ROOT / "script" / "depth-ctl", self.eww / "script" / "depth-ctl")
        shutil.copy2(EWW_ROOT / "config" / "depth-clock.conf",
                     self.eww / "config" / "depth-clock.conf")
        self.ctl = self.eww / "script" / "depth-ctl"
        launcher = self.eww / "eww-ctl"
        launcher.write_text("#!/bin/sh\nexit 0\n")
        launcher.chmod(0o755)

        binaries = self.root / "bin"
        binaries.mkdir()
        for name, body in (("eww", MOCK_EWW), ("niri", MOCK_NIRI),
                           ("magick", MOCK_BUILD), ("rembg", MOCK_BUILD)):
            binary = binaries / name
            binary.write_text(body)
            binary.chmod(0o755)

        self.wallpaper = self.root / "Katana Girl.png"
        self.wallpaper.write_bytes(b"not a real png")
        self.cache = self.root / "cache"
        self.state = self.root / "state"
        self.open_log = self.root / "open.json"
        self.build_log = self.root / "build.log"
        runtime = self.root / "runtime"
        runtime.mkdir()

        base = {key: value for key, value in os.environ.items()
                if key not in ("NIRI_SOCKET", "HYPRLAND_INSTANCE_SIGNATURE")}
        self.env = {
            **base,
            "PATH": f"{binaries}:{os.environ['PATH']}",
            "XDG_CACHE_HOME": str(self.cache),
            "XDG_RUNTIME_DIR": str(runtime),
            "XDG_CURRENT_DESKTOP": "niri",
            "MOCK_STATE": str(self.state),
            "MOCK_OPEN": str(self.open_log),
            "MOCK_BUILD_LOG": str(self.build_log),
        }

    def run_ctl(self, *args):
        return subprocess.run([str(self.ctl), *args], text=True,
                              capture_output=True, env=self.env,
                              cwd=self.root, timeout=30)

    def cutout_dir(self):
        name = self.wallpaper.name.rsplit(".", 1)[0]
        name = "".join(c if c.isalnum() or c in "._-" else "_" for c in name)
        digest = hashlib.sha1(str(self.wallpaper).encode()).hexdigest()[:8]
        return self.cache / "eww-depth-clock" / "assets" / f"{name}-{digest}"

    def opened(self):
        return json.loads(self.open_log.read_text())

    def assertNothingBuilt(self):
        self.assertFalse(self.build_log.exists(), "a build tool was invoked")
        self.assertFalse(self.cutout_dir().exists(), "a cutout directory was created")

    def test_wallpaper_without_cutout_only_hides_the_clock(self):
        result = self.run_ctl("wallpaper", str(self.wallpaper))

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("hidden (no cutout", result.stdout)
        self.assertIn("depth-ctl generate", result.stdout)
        self.assertFalse(self.open_log.exists())
        self.assertNothingBuilt()

    def test_use_without_cutout_fails_instead_of_building(self):
        result = self.run_ctl("use", str(self.wallpaper))

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("run: depth-ctl generate", result.stderr)
        self.assertFalse(self.open_log.exists())
        self.assertNothingBuilt()

    def test_wallpaper_with_cutout_opens_without_building(self):
        cutout = self.cutout_dir()
        cutout.mkdir(parents=True)
        build = cutout / "build.png"
        build.write_bytes(b"mask")
        (cutout / "meta.json").write_text(json.dumps({"engine": "rembg"}))

        result = self.run_ctl("wallpaper", str(self.wallpaper))

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("depth clock: open on LVDS-1", result.stdout)
        argv = self.opened()
        self.assertEqual(argv[argv.index("--screen") + 1], "LVDS-1")
        self.assertEqual(argv[argv.index("--size") + 1], "1366x580")
        self.assertEqual(argv[argv.index("--pos") + 1], "0x-35")
        self.assertEqual(build.read_bytes(), b"mask")
        self.assertFalse(self.build_log.exists(), "a build tool was invoked")

    def test_refresh_on_a_closed_clock_does_nothing(self):
        result = self.run_ctl("refresh")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("not open", result.stdout)
        self.assertFalse(self.open_log.exists())


if __name__ == "__main__":
    unittest.main()
