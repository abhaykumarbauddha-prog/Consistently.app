#!/usr/bin/env python3
"""Post-release verifier: checks live /version.json, asset URLs, filenames, and SHA-256."""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request


DEFAULT_DOMAINS = ["https://consistentlyapp.vercel.app"]


def fetch_json(url: str) -> tuple[int, dict | None, str | None]:
    sep = "&" if "?" in url else "?"
    busted = f"{url}{sep}t={int(time.time())}"
    req = urllib.request.Request(
        busted,
        headers={"Cache-Control": "no-cache", "User-Agent": "consistently-verify/1.0"},
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            body = resp.read().decode("utf-8", errors="replace")
            return resp.status, json.loads(body), None
    except urllib.error.HTTPError as e:
        return e.code, None, f"HTTP {e.code}"
    except Exception as e:
        return 0, None, str(e)


def verify_asset(
    url: str,
    expected_file_name: str | None,
    expected_sha256: str | None,
    check_sha256: bool,
) -> tuple[int, str, str | None]:
    """Downloads or HEADs asset, checks 200, filename match, and optional SHA-256."""
    req = urllib.request.Request(
        url,
        method="GET" if check_sha256 else "HEAD",
        headers={"User-Agent": "consistently-verify/1.0"},
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            status = resp.status
            cd = resp.headers.get("Content-Disposition") or ""
            m = re.search(r'filename="?([^";\s]+)"?', cd)
            actual_name = (
                m.group(1)
                if m
                else pathlib.Path(urllib.parse.urlparse(url).path).name
            )
            if expected_file_name and actual_name != expected_file_name:
                return status, "FAIL", f"filename mismatch ({actual_name} != {expected_file_name})"
            if check_sha256:
                h = hashlib.sha256()
                while True:
                    chunk = resp.read(1024 * 1024)
                    if not chunk:
                        break
                    h.update(chunk)
                actual = h.hexdigest().lower()
                if not expected_sha256 or actual != expected_sha256.lower():
                    return status, "FAIL", f"sha256 mismatch ({actual[:12]} != {str(expected_sha256)[:12]})"
            return status, "PASS", "OK"
    except urllib.error.HTTPError as e:
        return e.code, "FAIL", f"HTTP {e.code}"
    except Exception as e:
        return 0, "FAIL", str(e)


def wait_for_version(
    domain: str,
    expected_version: str,
    retries: int,
    interval_sec: int,
) -> tuple[dict | None, str | None]:
    url = f"{domain}/version.json"
    for attempt in range(1, retries + 1):
        status, data, err = fetch_json(url)
        if data and data.get("latest_version") == expected_version:
            return data, None
        got = data.get("latest_version") if data else err or f"HTTP {status}"
        print(f"Attempt {attempt}/{retries} for {url}: got {got}, waiting for {expected_version}...")
        if attempt < retries:
            time.sleep(interval_sec)
    return None, f"Timed out waiting for {url} to serve v{expected_version}"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--domains", nargs="+", default=DEFAULT_DOMAINS)
    parser.add_argument("--expected-version", default=None)
    parser.add_argument("--wait-retries", type=int, default=1)
    parser.add_argument("--wait-interval", type=int, default=10)
    parser.add_argument("--verify-sha256", action="store_true")
    args = parser.parse_args()

    local_manifest = json.loads(pathlib.Path("version.json").read_text(encoding="utf-8"))
    expected_version = (args.expected_version or local_manifest["latest_version"]).lstrip("v")

    rows: list[tuple[str, str, str, str]] = []
    failures = 0
    live_manifest: dict | None = None

    for domain in args.domains:
        data, err = wait_for_version(
            domain,
            expected_version,
            retries=args.wait_retries,
            interval_sec=args.wait_interval,
        )
        if err or data is None:
            rows.append((f"{domain}/version.json", "FAIL", "-", err or "Unavailable"))
            failures += 1
        else:
            live_manifest = live_manifest or data
            rows.append((
                f"{domain}/version.json",
                "PASS",
                "200",
                f"v{data.get('latest_version')}+{data.get('latest_build')}",
            ))

    manifest_to_check = live_manifest or local_manifest
    for key, info in (manifest_to_check.get("platforms") or {}).items():
        dl_url = info.get("download_url")
        if not dl_url:
            continue
        status, state, detail = verify_asset(
            dl_url,
            expected_file_name=info.get("file_name"),
            expected_sha256=info.get("sha256"),
            check_sha256=args.verify_sha256,
        )
        if state != "PASS":
            failures += 1
        rows.append((f"asset:{key}", state, str(status), detail or ""))

    print("\n| Target | Result | HTTP | Detail |")
    print("|---|---|---|---|")
    for target, state, http_code, detail in rows:
        print(f"| {target} | {state} | {http_code} | {detail} |")

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
