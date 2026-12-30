# Release Checklist — Consistently (`v1.0.0+1`)

## 1. Android Release Signing (Never Commit Secrets)

Generate your upload keystore once (outside git — ignored by `.gitignore`):

```sh
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `app/android/key.properties` (git-ignored):

```properties
storePassword=<YOUR_STORE_PASSWORD>
keyPassword=<YOUR_KEY_PASSWORD>
keyAlias=upload
storeFile=/Users/<YOUR_USER>/upload-keystore.jks
```

> If `app/android/key.properties` is missing, `app/android/app/build.gradle.kts` logs a warning and falls back to the debug key so local smoke-test builds still succeed. Never upload a debug-signed binary to Google Play.

## 2. Pre-Release Verification

```sh
cd /Users/abhaykumarbauddha/Consistently.app/app
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
flutter build macos --debug
```

## 3. Jan 1, 2027 Launch-Day Sequence (Exact Order)

1. **Tag `v1.0.0` and push `main`:**
   ```sh
   git push origin main
   git tag v1.0.0
   git push origin v1.0.0
   ```
2. **Wait for GitHub Actions (`.github/workflows/release.yml`):**
   - Builds parallel artifacts for Android (`arm64` + universal APK), macOS (`.dmg` + `.zip`), Windows (`x64.zip`), and Linux (`x64.tar.gz`).
   - Generates `SHA256SUMS.txt` and attaches everything to the `v1.0.0` GitHub Release.
   - *(Optional local macOS DMG: run `./scripts/package_macos_dmg.sh 1.0.0`.)*
3. **Update root `version.json`:**
   - Copy the exact `sha256` hashes from `SHA256SUMS.txt` and file sizes (`size_mb`) for every platform into `version.json`.
   - Confirm each `download_url` matches the live GitHub Release asset URL.
4. **Deploy updated website:**
   - Commit & push `version.json` so Vercel/Netlify deploys the updated `index.html`, `styles.css`, `app.js`, and `version.json`.
5. **Smoke-test every download link live:**
   - Open `https://consistently.app/#download` on Android, macOS, Windows, and Linux and verify OS auto-detection, download URLs, copyable SHA-256 checksums, and the First-Time Install Guide.
6. **Deploy Supabase schema & Edge Functions (see `DEPLOY_AND_WAITLIST.md`):**
   - Run `supabase-schema.sql` (idempotent).
   - Set secrets (`RESEND_API_KEY`, `RELEASE_ADMIN_SECRET`, `UNSUBSCRIBE_SECRET`, `FROM_EMAIL`).
   - Deploy `unsubscribe`, `notify-release`, and `welcome-subscriber`.
7. **Dry-run launch email first:**
   - Call `notify-release` with `"dry_run": true` and confirm `pending_count` looks right (zero emails sent).
8. **Send real launch email broadcast:**
   - Call `notify-release` with `"dry_run": false` to notify all registered non-unsubscribed waitlist users.

## 4. Final Pre-Push Checks

- [ ] Confirm `app/pubspec.yaml` is `1.0.0+1` and `CHANGELOG.md` includes `1.0.0+1`.
- [ ] Confirm `key.properties`, `*.jks`, `*.keystore`, `*.apk`, `*.dmg`, `*.exe`, `*.zip`, `*.tar.gz`, and `app/android/build/` are not tracked by git.
- [ ] Confirm real-device smoke test passed (create/check/skip/freeze habit, 2-min focus handoff, settings toggles, JSON export/import round-trip, direct APK updater intent).
- [ ] Decide on `icon.png` wordmark (`consistently.you` vs `consistently.app`) if updating store listing art.
- [ ] Review machine-drafted Hindi strings in `docs/L10N_REVIEW.md` before removing the `(Beta)` label.
