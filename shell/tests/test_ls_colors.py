"""Guard the static LS_COLORS table and the two loaders that read it."""
from pathlib import Path
import unittest

SHELL_DIR = Path(__file__).resolve().parents[1]
TABLE = SHELL_DIR / "ls-colors"
LOADERS = (SHELL_DIR / "fish" / "init.fish", SHELL_DIR / "bash" / "bashrc")

# ANSI SGR only: reset, bold (with or without the leading zero), foreground
# 30-37 and bright foreground 90-97. No 38;5, no 38;2, no background.
ALLOWED = {"0", "00", "1", "01"} | {str(c) for c in range(30, 38)} \
    | {str(c) for c in range(90, 98)}


def entries():
    for number, line in enumerate(TABLE.read_text().splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        key, sep, value = line.partition("=")
        if not sep or not value:
            raise AssertionError(f"{TABLE}:{number}: not key=value: {line!r}")
        yield number, key, value


class LsColorsTests(unittest.TestCase):
    def test_values_stay_inside_ansi_slots(self):
        for number, key, value in entries():
            for part in value.split(";"):
                with self.subTest(line=number, key=key, part=part):
                    self.assertIn(part, ALLOWED)

    def test_keys_are_unique(self):
        seen = {}
        for number, key, _ in entries():
            with self.subTest(key=key):
                self.assertNotIn(key, seen, f"duplicate at line {number}")
            seen[key] = number
        self.assertGreater(len(seen), 40)

    def test_base_groups_are_defined(self):
        keys = {key for _, key, _ in entries()}
        for key in ("no", "fi", "di", "ln", "ex", "or", "mi", "mh"):
            with self.subTest(key=key):
                self.assertIn(key, keys)

    def test_every_loader_reads_the_table(self):
        for loader in LOADERS:
            with self.subTest(loader=loader.name):
                self.assertIn("ls-colors", loader.read_text())


if __name__ == "__main__":
    unittest.main()
