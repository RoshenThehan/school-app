import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from bump_release_version import bump_pubspec, next_release_version


class NextReleaseVersionTests(unittest.TestCase):
    def test_increments_patch_and_build_number(self):
        self.assertEqual(
            next_release_version("1.0.2+2003", ["1.0.1+2002", "1.0.2+2003"]),
            "1.0.3+2004",
        )

    def test_uses_highest_historical_version_after_a_revert(self):
        self.assertEqual(
            next_release_version("1.0.1+2002", ["1.0.2+2003"]),
            "1.0.3+2004",
        )

    def test_refuses_to_exceed_android_version_code_limit(self):
        with self.assertRaisesRegex(ValueError, "limit"):
            next_release_version("1.0.2+2100000000", [])

    def test_updates_only_the_pubspec_version(self):
        with TemporaryDirectory() as directory:
            pubspec = Path(directory) / "pubspec.yaml"
            pubspec.write_text(
                "name: mobile\nversion: 1.0.2+2003\nenvironment:\n",
                encoding="utf-8",
            )

            self.assertEqual(
                bump_pubspec(pubspec, ["1.0.1+2002", "1.0.2+2003"]),
                "1.0.3+2004",
            )
            self.assertEqual(
                pubspec.read_text(encoding="utf-8"),
                "name: mobile\nversion: 1.0.3+2004\nenvironment:\n",
            )


if __name__ == "__main__":
    unittest.main()
