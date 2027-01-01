#!/usr/bin/env python3
"""Bump the Flutter release patch and monotonically increasing Android build number."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path
from typing import Iterable


PUBSPEC_PATH = Path("pubspec.yaml")
ANDROID_MAX_VERSION_CODE = 2_100_000_000
VERSION_DECLARATION = re.compile(
    r"(?m)^(version:\s*)(\d+\.\d+\.\d+\+\d+)(\s*(?:#.*)?)$"
)
VERSION_VALUE = re.compile(r"(\d+)\.(\d+)\.(\d+)\+(\d+)")
HISTORICAL_VERSION = re.compile(
    r"(?m)^[+-]version:\s*(\d+\.\d+\.\d+\+\d+)\s*$"
)


def parse_version(value: str) -> tuple[int, int, int, int]:
    match = VERSION_VALUE.fullmatch(value)
    if match is None:
        raise ValueError(f"Unsupported Flutter version format: {value!r}")
    return tuple(map(int, match.groups()))


def next_release_version(current: str, history: Iterable[str]) -> str:
    versions = [parse_version(current), *(parse_version(item) for item in history)]
    latest_semver = max(version[:3] for version in versions)
    highest_build_number = max(version[3] for version in versions)

    if highest_build_number >= ANDROID_MAX_VERSION_CODE:
        raise ValueError(
            f"Android versionCode limit {ANDROID_MAX_VERSION_CODE} has been reached."
        )

    major, minor, patch = latest_semver
    return f"{major}.{minor}.{patch + 1}+{highest_build_number + 1}"


def git_version_history() -> list[str]:
    shallow = subprocess.run(
        ["git", "rev-parse", "--is-shallow-repository"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()
    if shallow != "false":
        raise RuntimeError(
            "A complete Git history is required to prevent reusing a release version."
        )

    history = subprocess.run(
        ["git", "log", "--all", "-p", "--format=", "--", "pubspec.yaml"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return HISTORICAL_VERSION.findall(history)


def bump_pubspec(path: Path, history: Iterable[str]) -> str:
    contents = path.read_text(encoding="utf-8")
    matches = list(VERSION_DECLARATION.finditer(contents))
    if len(matches) != 1:
        raise ValueError(
            f"Expected exactly one numeric version declaration in {path}; found {len(matches)}."
        )

    match = matches[0]
    new_version = next_release_version(match.group(2), history)
    updated = (
        contents[: match.start(2)]
        + new_version
        + contents[match.end(2) :]
    )
    path.write_text(updated, encoding="utf-8")
    return new_version


def main() -> int:
    try:
        new_version = bump_pubspec(PUBSPEC_PATH, git_version_history())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"Release version bump failed: {error}", file=sys.stderr)
        return 1

    print(new_version)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
