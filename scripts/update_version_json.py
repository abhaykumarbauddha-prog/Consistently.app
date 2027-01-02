#!/usr/bin/env python3
"""Update root version.json automatically from release-assets/ and app/pubspec.yaml."""

from __future__ import annotations

import datetime as dt
import hashlib
import json
import os
import pathlib
import re
import sys


REPO_URL = "https://github.com/abhaykumarbauddha-prog/Consistently.app"


def sha256_file(path: pathlib.Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def size_mb(path: pathlib.Path) -> float:
    return round(path.stat().st_size / (1024 * 1024), 2)


def read_build_number(pubspec_path: pathlib.Path) -> int:
    text = pubspec_path.read_text(encoding="utf-8")
    m = re.search(r"^version:\s*[^\s+]+\+(\d+)\s*$", text, re.MULTILINE)
    if not m:
        raise ValueError(f"Could not parse build number from {pubspec_path}")
    return int(m.group(1))


def main() -> int:
    tag = os.environ.get("RELEASE_TAG", "").strip()
    if not tag.startswith("v"):
        print("Error: RELEASE_TAG must start with 'v' (e.g. v1.0.2)", file=sys.stderr)
        return 1

    version = tag[1:]
    assets_dir = pathlib.Path(os.environ.get("ASSETS_DIR", "release-assets"))
    version_json_path = pathlib.Path("version.json")
    pubspec_path = pathlib.Path("app/pubspec.yaml")

    existing = json.loads(version_json_path.read_text(encoding="utf-8"))
    build_number = read_build_number(pubspec_path)
    published_at = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    platform_files = {
        "android": f"consistently-{tag}-android-arm64.apk",
        "android_universal": f"consistently-{tag}-android-universal.apk",
        "macos": f"consistently-{tag}-macos.dmg",
        "windows": f"consistently-{tag}-windows-x64.zip",
        "linux": f"consistently-{tag}-linux-x64.tar.gz",
    }

    platforms = dict(existing.get("platforms", {}))
    updated_count = 0
    for key, file_name in platform_files.items():
        artifact_path = assets_dir / file_name
        if not artifact_path.is_file():
            artifact_path = next(assets_dir.rglob(file_name), None)
        if artifact_path is None or not artifact_path.is_file():
            print(f"Warning: missing artifact {file_name} under {assets_dir}")
            continue
        platforms[key] = {
            "file_name": file_name,
            "download_url": f"{REPO_URL}/releases/download/{tag}/{file_name}",
            "size_mb": size_mb(artifact_path),
            "sha256": sha256_file(artifact_path),
            "store_url": None,
            "status": "available",
        }
        updated_count += 1

    if updated_count == 0:
        print(
            f"Error: zero release artifacts found for {tag} under {assets_dir}",
            file=sys.stderr,
        )
        return 1

    platforms.setdefault(
        "ios",
        {
            "file_name": None,
            "download_url": None,
            "size_mb": None,
            "sha256": None,
            "store_url": None,
            "status": "coming_soon",
        },
    )

    updated = {
        "latest_version": version,
        "latest_build": build_number,
        "min_supported_build": existing.get("min_supported_build", 1),
        "published_at": published_at,
        "release_page_url": f"{REPO_URL}/releases/tag/{tag}",
        "release_notes": existing.get(
            "release_notes",
            [f"Consistently {tag} release with improvements and fixes."],
        ),
        "platforms": platforms,
    }

    version_json_path.write_text(json.dumps(updated, indent=2) + "\n", encoding="utf-8")
    print(f"Updated version.json -> {version} (build {build_number})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
