#!/usr/bin/env python3
"""Verify both domains serve the exact same /version.json and all asset URLs return 200."""

from __future__ import annotations

import json
import pathlib
import sys
import urllib.error
import urllib.request


DOMAINS = [
    "https://consistentlyapp.vercel.app",
]


def fetch_json(url: str) -> tuple[int, dict | None, str | None]:
    req = urllib.request.Request(
        url,
        headers={"Cache-Control": "no-cache", "User-Agent": "consistently-check/1.0"},
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            body = resp.read().decode("utf-8", errors="replace")
            return resp.status, json.loads(body), None
    except urllib.error.HTTPError as e:
        return e.code, None, f"HTTP {e.code}"
    except Exception as e:
        return 0, None, str(e)


def check_url_200(url: str) -> tuple[int, str | None]:
    for method in ("HEAD", "GET"):
        req = urllib.request.Request(
            url,
            method=method,
            headers={"User-Agent": "consistently-check/1.0"},
        )
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                return resp.status, None
        except urllib.error.HTTPError as e:
            if method == "HEAD" and e.code == 405:
                continue
            return e.code, f"HTTP {e.code}"
        except Exception as e:
            return 0, str(e)
    return 0, "Failed"


def main() -> int:
    local_manifest = json.loads(pathlib.Path("version.json").read_text(encoding="utf-8"))
    expected_version = local_manifest["latest_version"]
    expected_build = local_manifest["latest_build"]
    print(f"Expected version.json: v{expected_version} (build {expected_build})")

    failures = 0
    for domain in DOMAINS:
        url = f"{domain}/version.json"
        status, data, err = fetch_json(url)
        if err or data is None:
            print(f"[FAIL] {url} -> status={status} err={err}")
            failures += 1
            continue
        got_v = data.get("latest_version")
        got_b = data.get("latest_build")
        if got_v != expected_version or got_b != expected_build:
            print(
                f"[FAIL] {url} -> served v{got_v} (build {got_b}), expected v{expected_version} (build {expected_build})"
            )
            failures += 1
        else:
            print(f"[PASS] {url} -> v{got_v} (build {got_b})")

    for key, info in (local_manifest.get("platforms") or {}).items():
        dl_url = info.get("download_url")
        if not dl_url:
            continue
        status, err = check_url_200(dl_url)
        if status != 200 or err:
            print(f"[FAIL] {key}: {dl_url} -> status={status} err={err}")
            failures += 1
        else:
            print(f"[PASS] {key}: {dl_url} -> HTTP {status}")

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
