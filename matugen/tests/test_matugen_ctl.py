"""Exercise matugen-ctl's render-only command and passthrough contract."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


MATUGEN_ROOT = Path(__file__).resolve().parents[1]
CTL = MATUGEN_ROOT / "matugen-ctl"


class MatugenCtlTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="matugen ctl ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        # Two axes share one store root: theme/palette and theme/feel.
        self.theme_store = self.root / "theme" / "palette"
        self.feel_store = self.root / "theme" / "feel"
        self.palette_dir = self.root / "noctalia-palettes"
        self.env = {
            **os.environ,
            "THEME_ROOT": str(self.theme_store),
            "FEEL_ROOT": str(self.feel_store),
            "NOCTALIA_PALETTES_DIR": str(self.palette_dir),
        }

    def call(self, *args, **overrides):
        return subprocess.run(
            [str(CTL), *args], capture_output=True, text=True,
            env={**self.env, **overrides}, timeout=30, cwd="/",
        )

    def test_help_prints_usage(self):
        result = self.call("--help")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Usage: matugen-ctl", result.stdout)

    def test_default_command_is_help(self):
        result = self.call()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Usage: matugen-ctl", result.stdout)

    def test_unknown_command_fails_loudly(self):
        result = self.call("apply")
        self.assertEqual(result.returncode, 2)
        self.assertIn("unknown command", result.stderr)

    def test_copy_without_scripts_fails_loudly(self):
        lonely = self.root / "copied"
        lonely.mkdir()
        shutil.copy2(CTL, lonely / "matugen-ctl")
        result = subprocess.run(
            [str(lonely / "matugen-ctl"), "list"], capture_output=True,
            text=True, env=self.env, timeout=10, cwd="/",
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("script/palette.sh", result.stderr)

    def test_symlinked_entry_point_finds_its_scripts(self):
        entry = self.root / "bin" / "matugen-ctl"
        entry.parent.mkdir()
        entry.symlink_to(CTL)
        result = subprocess.run(
            [str(entry), "list"], capture_output=True, text=True,
            env=self.env, timeout=30, cwd="/",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("wallpaper-based", result.stdout)

    def test_list_shows_palettes_and_profiles_only(self):
        result = self.call("list")
        self.assertEqual(result.returncode, 0, result.stderr)
        for expected in ("wallpaper-based", "kanagawa-dragon-lotus", "dark",
                         "light", "default"):
            with self.subTest(expected=expected):
                self.assertIn(expected, result.stdout)
        # Consumers belong to the flipper, not to the engine.
        self.assertNotIn("consumers:", result.stdout)
        self.assertNotIn("kitty", result.stdout)

    def test_palette_requires_a_source(self):
        result = self.call("palette")
        self.assertEqual(result.returncode, 2)
        self.assertIn("needs a wallpaper", result.stderr)

    def test_feel_requires_a_profile(self):
        result = self.call("feel")
        self.assertEqual(result.returncode, 2)
        self.assertIn("needs a profile", result.stderr)

    def test_palette_dry_run_passes_the_store_prefix_and_writes_nothing(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("wallpaper-based", result.stdout)
        self.assertIn(f"{self.theme_store}/generated/matugen", result.stdout)
        self.assertFalse(self.theme_store.exists())

    def test_palette_dry_run_uses_the_blueprint_theme(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/light.json"
        result = self.call("palette", "--dry-run", str(blueprint))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("kanagawa-dragon-lotus", result.stdout)
        self.assertIn(f"-p {self.theme_store}/generated/matugen", result.stdout)
        self.assertFalse(self.theme_store.exists())

    def test_palette_dry_run_forwards_a_scheme_for_images(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image),
                           "--scheme", "scheme-vibrant")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--type scheme-vibrant", result.stdout)

    def test_palette_scheme_accepts_the_equals_form(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image),
                           "--scheme=scheme-content")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--type scheme-content", result.stdout)

    def test_palette_without_scheme_keeps_the_matugen_default(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("--type", result.stdout)

    def test_palette_dry_run_forwards_a_mode_for_images(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image), "--mode", "light")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--mode light", result.stdout)
        self.assertIn("config.light.toml", result.stdout)

    def test_palette_mode_accepts_the_equals_form(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image), "--mode=dark")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--mode dark", result.stdout)

    def test_palette_without_mode_renders_dark(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("config.dark.toml", result.stdout)
        self.assertIn("--mode dark", result.stdout)

    def test_palette_mode_rejects_unknown_values(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image), "--mode", "amoled")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--mode hanya light atau dark", result.stderr)

    def test_palette_mode_rejects_blueprints(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/light.json"
        result = self.call("palette", str(blueprint), "--mode", "light")
        self.assertEqual(result.returncode, 2)
        self.assertIn("hanya untuk sumber gambar", result.stderr)

    def test_palette_scheme_needs_a_value(self):
        result = self.call("palette", "--scheme")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--scheme butuh nama", result.stderr)

    def test_palette_scheme_needs_an_image_source(self):
        result = self.call("palette", "--scheme", "scheme-vibrant")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--scheme butuh sumber gambar", result.stderr)

    def test_palette_schemes_lists_the_canonical_names(self):
        result = self.call("palette", "--schemes")
        self.assertEqual(result.returncode, 0, result.stderr)
        names = result.stdout.split()
        self.assertEqual(len(names), 10)
        self.assertIn("scheme-tonal-spot", names)
        self.assertIn("scheme-smart", names)

    def test_palette_scheme_rejects_an_unknown_name(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        result = self.call("palette", "--dry-run", str(image),
                           "--scheme", "muted")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--scheme tidak dikenal: muted", result.stderr)
        self.assertIn("scheme-vibrant", result.stderr)

    def test_palette_scheme_rejects_blueprints(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/light.json"
        result = self.call("palette", str(blueprint),
                           "--scheme", "scheme-vibrant")
        self.assertEqual(result.returncode, 2)
        self.assertIn("hanya untuk sumber gambar", result.stderr)

    def test_missing_source_fails_like_the_renderer(self):
        result = self.call("palette", str(self.root / "absent.png"))
        self.assertEqual(result.returncode, 1)
        self.assertIn("sumber tidak ada", result.stderr)
        self.assertFalse(self.theme_store.exists())

    def test_reload_is_not_an_engine_command(self):
        result = self.call("reload", "scss")
        self.assertEqual(result.returncode, 2)
        self.assertIn("unknown command: reload", result.stderr)

    def test_feel_dry_run_renders_the_hypr_part_only(self):
        result = self.call("feel", "default", "--wm", "hypr", "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("hypr.json", result.stdout)
        self.assertIn("apps.json", result.stdout)
        self.assertNotIn("niri.json", result.stdout)
        self.assertIn("wm: hypr", result.stderr)
        self.assertFalse(self.feel_store.exists())

    def test_feel_niri_renders_the_niri_part_only(self):
        result = self.call("feel", "default", "--wm", "niri", "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("apps.json", result.stdout)
        self.assertIn("niri.json", result.stdout)
        self.assertNotIn("hypr.json", result.stdout)
        self.assertIn("wm: niri", result.stderr)

    def test_feel_rejects_unknown_profile(self):
        result = self.call("feel", "absent", "--dry-run")
        self.assertEqual(result.returncode, 2)
        self.assertIn("feel profile tidak ada", result.stderr)

    def test_feel_rejects_unknown_wm(self):
        result = self.call("feel", "default", "--wm", "sway", "--dry-run")
        self.assertEqual(result.returncode, 2)
        self.assertIn("wm tidak dikenal", result.stderr)

    def test_porter_requires_a_theme(self):
        result = self.call("porter")
        self.assertEqual(result.returncode, 2)
        self.assertIn("needs a theme", result.stderr)

    def test_porter_dry_run_writes_nothing(self):
        result = self.call("porter", "kanagawa-dragon-lotus", "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("merge", result.stdout)
        self.assertIn(str(self.palette_dir / "kanagawa-dragon-lotus.json"), result.stdout)
        self.assertFalse(self.palette_dir.exists())

    def test_porter_rejects_an_unknown_theme(self):
        result = self.call("porter", "absent")
        self.assertEqual(result.returncode, 1)
        self.assertIn("blueprint tidak ada", result.stderr)
        self.assertFalse(self.palette_dir.exists())

    @unittest.skipUnless(shutil.which("matugen") and shutil.which("jq"),
                         "matugen and jq are required")
    def test_porter_renders_dark_and_light_from_the_blueprint(self):
        result = self.call("porter", "kanagawa-dragon-lotus")
        self.assertEqual(result.returncode, 0, result.stderr)
        target = self.palette_dir / "kanagawa-dragon-lotus.json"
        self.assertTrue(target.is_file())
        text = target.read_text()
        self.assertNotIn("{{", text)
        data = json.loads(text)
        self.assertEqual(set(data), {"dark", "light"})
        self.assertEqual(data["dark"]["mPrimary"], "#8ba4b0")
        self.assertEqual(data["light"]["mPrimary"], "#4d699b")
        self.assertEqual(data["dark"]["mSurface"], "#181616")
        self.assertEqual(data["light"]["mSurface"], "#f2ecbc")
        self.assertEqual(data["dark"]["terminal"]["normal"]["red"], "#c4746e")
        self.assertEqual(data["light"]["terminal"]["bright"]["white"], "#43436c")
        for mode in ("dark", "light"):
            block = data[mode]
            for key in ("mPrimary", "mOnPrimary", "mSecondary", "mTertiary",
                        "mError", "mSurface", "mOnSurface", "mSurfaceVariant",
                        "mOnSurfaceVariant", "mOutline", "mShadow", "mHover"):
                with self.subTest(mode=mode, key=key):
                    self.assertRegex(block[key], r"^#[0-9a-fA-F]{6}$")

    def test_porter_output_matches_the_installed_palette_when_present(self):
        installed = Path.home() / ".config/noctalia/palettes/kanagawa-dragon-lotus.json"
        if not installed.is_file():
            self.skipTest("no installed kanagawa-dragon-lotus palette")
        result = self.call("porter", "kanagawa-dragon-lotus")
        self.assertEqual(result.returncode, 0, result.stderr)
        rendered = self.palette_dir / "kanagawa-dragon-lotus.json"
        self.assertEqual(rendered.read_text(), installed.read_text())

    def test_status_is_not_an_engine_command(self):
        result = self.call("status")
        self.assertEqual(result.returncode, 2)
        self.assertIn("unknown command: status", result.stderr)

    def fake_matugen(self, bin_dir, tag):
        fake = bin_dir / "matugen"
        fake.write_text(
            "#!/usr/bin/env bash\n"
            "set -e\n"
            "out=''; cfg=''\n"
            "while (( $# )); do\n"
            "    case $1 in -p) out=$2; shift 2 ;; -c) cfg=$2; shift 2 ;; *) shift ;; esac\n"
            "done\n"
            f"tag={json.dumps(tag)}\n"
            "while IFS= read -r rel; do\n"
            "    mkdir -p -- \"$out/$(dirname -- \"$rel\")\"\n"
            "    printf '%s:%s\\n' \"$tag\" \"$rel\" > \"$out/$rel\"\n"
            "done < <(awk '\n"
            "    /^[[:space:]]*output_path[[:space:]]*=/ {\n"
            "        line=$0; sub(/^[^=]*=/, \"\", line)\n"
            "        gsub(/^[[:space:]]+|[[:space:]]+$/, \"\", line)\n"
            "        gsub(/^\\042|\\042$/, \"\", line)\n"
            "        sub(/^\\//, \"\", line)\n"
            "        print line\n"
            "    }' \"$cfg\")\n"
        )
        fake.chmod(0o755)
        return fake

    def test_targeted_render_only_replaces_selected_templates(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.fake_matugen(bin_dir, "A")
        env = {**self.env, "PATH": f"{bin_dir}:{os.environ['PATH']}"}
        result = self.call("palette", str(blueprint), **{"PATH": env["PATH"]})
        self.assertEqual(result.returncode, 0, result.stderr)
        out = self.theme_store / "generated" / "matugen" / "kanagawa-dragon-lotus"
        self.assertEqual(len([p for p in out.rglob("*") if p.is_file()]), 17)

        self.fake_matugen(bin_dir, "B")
        result = self.call("palette", str(blueprint), "--target", "kitty",
                           "--target", "foot", **{"PATH": env["PATH"]})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len([p for p in out.rglob("*") if p.is_file()]), 17)
        self.assertEqual((out / "kitty/theme.conf").read_text(), "B:kitty/theme.conf\n")
        self.assertEqual((out / "foot/theme.ini").read_text(), "B:foot/theme.ini\n")
        self.assertEqual((out / "nvim/theme.lua").read_text(), "A:nvim/theme.lua\n")
        meta = self.theme_store / "generated/.meta/matugen/kanagawa-dragon-lotus.meta"
        self.assertIn("targets=", meta.read_text())
        self.assertIn("kitty", meta.read_text())
        self.assertIn("nvim", meta.read_text())

    def test_targeted_render_without_baseline_is_refused(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.fake_matugen(bin_dir, "A")
        result = self.call("palette", str(blueprint), "--target", "kitty",
                           PATH=f"{bin_dir}:{os.environ['PATH']}")
        self.assertEqual(result.returncode, 1)
        self.assertIn("render bertarget butuh output lengkap", result.stderr)
        self.assertFalse((self.theme_store / "current").exists())

    def test_targeted_render_rejects_different_variant_without_changing_output(self):
        dark = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        light = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/light.json"
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.fake_matugen(bin_dir, "A")
        path = f"{bin_dir}:{os.environ['PATH']}"
        self.assertEqual(self.call("palette", str(dark), PATH=path).returncode, 0)
        result = self.call("palette", str(light), "--target", "kitty", PATH=path)
        self.assertEqual(result.returncode, 1)
        self.assertIn("render penuh diperlukan", result.stderr)
        out = self.theme_store / "generated" / "matugen" / "kanagawa-dragon-lotus"
        self.assertEqual((out / "kitty/theme.conf").read_text(), "A:kitty/theme.conf\n")

    def test_targeted_render_failure_keeps_the_previous_output(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.fake_matugen(bin_dir, "A")
        path = f"{bin_dir}:{os.environ['PATH']}"
        self.assertEqual(self.call("palette", str(blueprint), PATH=path).returncode, 0)
        self.fake_matugen(bin_dir, "B")
        (bin_dir / "matugen").write_text("#!/usr/bin/env bash\nexit 1\n")
        (bin_dir / "matugen").chmod(0o755)
        result = self.call("palette", str(blueprint), "--target", "kitty", PATH=path)
        self.assertEqual(result.returncode, 1)
        out = self.theme_store / "generated" / "matugen" / "kanagawa-dragon-lotus"
        self.assertEqual((out / "kitty/theme.conf").read_text(), "A:kitty/theme.conf\n")

    def test_targeted_render_rejects_an_unknown_template(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        result = self.call("palette", "--dry-run", str(blueprint), "--target", "absent")
        self.assertEqual(result.returncode, 2)
        self.assertIn("target tidak ada", result.stderr)

    def test_targeted_dry_run_prints_targets_and_writes_nothing(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        result = self.call("palette", "--dry-run", str(blueprint), "--target", "kitty")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("[dry]  targets: kitty", result.stdout)
        self.assertFalse(self.theme_store.exists())

    @unittest.skipUnless(shutil.which("matugen"), "matugen is required")
    def test_named_gtk_target_renders_colour_declarations_without_placeholders(self):
        blueprint = MATUGEN_ROOT / "core/palette/kanagawa-dragon-lotus/blueprint/dark.json"
        result = self.call("palette", str(blueprint))
        self.assertEqual(result.returncode, 0, result.stderr)
        css = self.theme_store / "generated/matugen/kanagawa-dragon-lotus/gtk/colors.css"
        text = css.read_text()
        self.assertNotIn("{{", text)
        self.assertIn("@define-color window_bg_color #181616;", text)
        self.assertIn("@define-color accent_color #8ba4b0;", text)
        self.assertNotIn("font-family", text)

    def test_palette_renders_into_the_store_without_flipping_current(self):
        image = self.root / "wall.png"
        image.write_bytes(b"")
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        fake = bin_dir / "matugen"
        fake.write_text(
            "#!/usr/bin/env bash\n"
            "out=''\n"
            "while (( $# )); do\n"
            "    case $1 in -p) out=$2; shift 2 ;; *) shift ;; esac\n"
            "done\n"
            "mkdir -p -- \"$out\"\n"
            "printf 'theme\\n' > \"$out/theme.conf\"\n"
        )
        fake.chmod(0o755)

        result = self.call("palette", str(image),
                           PATH=f"{bin_dir}:{os.environ['PATH']}")
        self.assertEqual(result.returncode, 0, result.stderr)
        target = self.theme_store / "generated" / "matugen" / "wallpaper-based"
        self.assertTrue((target / "theme.conf").is_file())
        self.assertFalse((self.theme_store / "current").exists())
        self.assertIn("generated/matugen/wallpaper-based", result.stdout)


if __name__ == "__main__":
    unittest.main()
