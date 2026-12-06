"""Exercise noctalia-ctl's render-only palette contract."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


NOCTALIA_ROOT = Path(__file__).resolve().parents[1]
CTL = NOCTALIA_ROOT / "noctalia-ctl"

SCHEMES = (
    "m3-tonal-spot", "m3-content", "m3-fruit-salad", "m3-rainbow",
    "m3-monochrome", "vibrant", "faithful", "soft", "dysfunctional", "muted",
)


class NoctaliaCtlTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="noctalia ctl ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

        # palette.sh resolves the config under $HOME/.dotfile/noctalia.
        engine = self.root / ".dotfile" / "noctalia"
        configs = engine / "core" / "palette" / "wallpaper-based"
        configs.mkdir(parents=True)
        for mode in ("dark", "light"):
            (configs / f"config.{mode}.toml").write_text("[templates.x]\n")

        self.bin = self.root / "bin"
        self.bin.mkdir()
        noctalia = self.bin / "noctalia"
        noctalia.write_text("#!/usr/bin/env bash\nexit 1\n")
        noctalia.chmod(0o755)

        self.state = self.root / "state"
        self.theme_store = self.root / "theme"
        self.env = {
            **os.environ,
            "HOME": str(self.root),
            "XDG_STATE_HOME": str(self.state),
            "XDG_CACHE_HOME": str(self.root / "cache"),
            "THEME_ROOT": str(self.theme_store),
            "PATH": f"{self.bin}:{os.environ['PATH']}",
        }

    def call(self, *args, **overrides):
        return subprocess.run(
            [str(CTL), *args], capture_output=True, text=True,
            env={**self.env, **overrides}, timeout=30, cwd="/",
        )

    def image(self):
        path = self.root / "wall.png"
        path.write_bytes(b"")
        return path

    def settings(self, body):
        self.state.joinpath("noctalia").mkdir(parents=True, exist_ok=True)
        self.state.joinpath("noctalia", "settings.toml").write_text(body)

    def test_schemes_prints_the_canonical_names(self):
        result = self.call("palette", "--schemes")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.split(), list(SCHEMES))

    def test_dry_run_defaults_to_dark(self):
        result = self.call("palette", "--dry-run", str(self.image()))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("config.dark.toml", result.stdout)
        self.assertIn("mode dark", result.stdout)
        self.assertFalse(self.theme_store.exists())

    def test_mode_selects_the_config_and_default_mode(self):
        result = self.call("palette", "--dry-run", str(self.image()),
                           "--mode", "light")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("config.light.toml", result.stdout)
        self.assertIn("mode light", result.stdout)

    def test_mode_accepts_the_equals_form(self):
        result = self.call("palette", "--dry-run", str(self.image()),
                           "--mode=light")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("config.light.toml", result.stdout)

    def test_mode_falls_back_to_the_shell_setting(self):
        self.settings('[theme]\nmode = "light"\n')
        result = self.call("palette", "--dry-run", str(self.image()))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("config.light.toml", result.stdout)

    def test_mode_rejects_unknown_values(self):
        result = self.call("palette", "--dry-run", str(self.image()),
                           "--mode", "smart")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--mode hanya light atau dark", result.stderr)

    def test_mode_needs_a_value(self):
        result = self.call("palette", "--mode")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--mode butuh light atau dark", result.stderr)

    def test_scheme_is_forwarded_to_the_wallpaper_render(self):
        result = self.call("palette", "--dry-run", str(self.image()),
                           "--scheme", "m3-rainbow")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--scheme m3-rainbow", result.stdout)

    def test_scheme_accepts_the_equals_form(self):
        result = self.call("palette", "--dry-run", str(self.image()),
                           "--scheme=m3-rainbow")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--scheme m3-rainbow", result.stdout)

    def test_render_never_flips_current(self):
        result = self.call("palette", "--dry-run", str(self.image()))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse((self.theme_store / "current").exists())


if __name__ == "__main__":
    unittest.main()
