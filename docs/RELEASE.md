# Consistently Release Process

This guide documents the end-to-end release pipeline for Android, macOS, Windows, and Linux.

---

## 1. Pre-Release Checklist
1. Confirm tests & formatting pass in `app/`:
   ```sh
   cd app && dart format --set-exit-if-changed . && flutter analyze --no-fatal-infos && flutter test
   ```
2. Confirm GitHub Secrets for permanent Android signing are present (see [SIGNING.md](SIGNING.md)).
3. Bump `version:` in `app/pubspec.yaml` (for example `1.0.4+5` — CI fails if the `X.Y.Z` part does not match the `vX.Y.Z` tag).
4. Update `CHANGELOG.md` and `app/assets/CHANGELOG.md` if needed.

---

## 2. Tag & Trigger Builds
```sh
git add -A
git commit -m "chore(release): prepare vX.Y.Z+N"
git push origin main
git tag vX.Y.Z
git push origin vX.Y.Z
```

---

## 3. Automated Pipeline (`.github/workflows/release.yml`)
1. **4 parallel build jobs** (`android`, `macos`, `windows`, `linux`):
   - Verify `pubspec.yaml` version matches the git tag.
   - Pass `--build-name` and `--build-number` explicitly to `flutter build`.
   - Sign Android APKs with the permanent keystore and print each APK's `SHA256:` certificate fingerprint.
2. **`release` job**:
   - Generates `SHA256SUMS.txt` and attaches all assets to the GitHub Release.
   - Runs `scripts/update_version_json.py` to update `version.json` with the new version, build number, file sizes, and real SHA-256 hashes, then commits & pushes `version.json` to `main`.
   - **Bot commit `[skip ci]` policy:** The bot commit uses `[skip ci]` intentionally so GitHub Actions does not run a redundant `ci.yml` Flutter test pass for a `version.json`-only commit, while Vercel still deploys `version.json` automatically. *(If you ever enable a Vercel Ignored Build Step that skips `[skip ci]`, remove `[skip ci]` from `release.yml`.)*
3. **`verify_release` job** (runs after `release`):
   - Polls `https://consistentlyapp.vercel.app/version.json` (up to 24 retries × 10s) until it serves `vX.Y.Z`.
   - Downloads every platform asset in `version.json`, checks `HTTP 200`, verifies `file_name`, and verifies the live `SHA-256` matches `version.json`.
   - Prints a summary table to the workflow log and `$GITHUB_STEP_SUMMARY`, failing the workflow if anything mismatches.

---

## 4. Post-Release Check
- Open **GitHub Actions → Release Builds** and confirm all jobs (including `Verify Live Release & SHA-256`) are green.
- On Android and macOS, open **Settings → Update diagnostics → Check now** to confirm the update appears cleanly.
