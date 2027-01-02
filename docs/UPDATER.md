# Consistently In-App Updater Architecture & Test Plan

Consistently's updater is **privacy-first and opt-out-safe**:
- Fetches only static JSON (`https://consistentlyapp.vercel.app/version.json`) with zero user/device identifiers.
- Makes **zero** network requests when **Check for app updates** is OFF.
- Verifies HTTPS on both manifest and final download URL (after redirects) and checks **SHA-256** before opening any file, deleting tampered downloads immediately.
- Never touches the local Drift SQLite database.

---

## 1. What Works Today vs. What Needs Signed Installers

| Platform | Current Behavior (`v1.0.3+`) | Requirements for Silent / One-Click Self-Update |
|----------|------------------------------|--------------------------------------------------|
| **Android (`direct`)** | Queries `Build.SUPPORTED_ABIS` (`arm64-v8a` → `android` APK, else `android_universal`), checks `canRequestPackageInstalls()` (opening Android's "Install unknown apps" setting if needed), verifies SHA-256, and launches system package installer via `FileProvider`. | Already one-tap once "Install unknown apps" is granted and a permanent keystore signs every release ([SIGNING.md](SIGNING.md)). |
| **macOS** | Downloads `.dmg`, verifies SHA-256, and runs `open <dmg>`. User drags `consistently.app` to `/Applications` (Gatekeeper may require System Settings → Open Anyway on unsigned builds). | True background/silent update requires **Apple Developer ID signing + notarization** and **Sparkle** (`sparkle_updater`). |
| **Windows** | Downloads `.zip`, verifies SHA-256, and opens it in Explorer. User extracts and replaces the app folder. | Silent/in-place update requires a **signed MSIX** or **Inno Setup `.exe` installer** (and Authenticode code signing). |
| **Linux** | Downloads `.tar.gz`, verifies SHA-256, and opens it via `xdg-open`. User extracts to replace the bundle. | Self-contained updates require Flatpak/Snap or an AppImage updater. |
| **iOS** | Opens App Store / TestFlight `store_url` externally (no binary downloads). | Handled by App Store / TestFlight. |

---

## 2. Version & Build Number Parity

- `app/pubspec.yaml` (`version: X.Y.Z+N`) is the single source of truth.
- [.github/workflows/release.yml](../.github/workflows/release.yml) verifies `X.Y.Z == tag` on all 4 platform jobs, fails if they disagree, and passes `--build-name` and `--build-number` explicitly to `flutter build`.
- In-app, `PackageInfo.fromPlatform()` reads the compiled version/build, and **Settings → Update diagnostics** displays the exact installed build, manifest URL, last check time, manifest version, comparison result, chosen platform asset, and last error.

---

## 3. Manual Test Plan (`1.0.3` → `1.0.4-test`)

> **Status:** `UNVERIFIED` on physical devices until executed with a signed `v1.0.4-test` release.

### Android (`UNVERIFIED`)
1. Install `v1.0.3` (signed with your permanent keystore from [SIGNING.md](SIGNING.md)) and create 1 sample habit.
2. Publish a `v1.0.4-test` release (build `5`) and confirm `version.json` on `consistentlyapp.vercel.app` serves `1.0.4` (`build: 5`).
3. Open **Settings → Update diagnostics** → tap **Check now**.
4. Confirm it shows `Update available (v1.0.4+5)` and `Chosen platform (android)` (on arm64).
5. Tap **Update Now**, grant **Install unknown apps** if prompted, confirm SHA-256 passes, and complete the Android system install prompt.
6. Reopen Consistently and confirm it now reports `v1.0.4+5` and your sample habit is intact.

### macOS (`UNVERIFIED`)
1. Install `v1.0.3` in `/Applications` and create 1 sample habit.
2. Open **Settings → Update diagnostics** → tap **Check now** against `v1.0.4-test`.
3. Tap **Update Now** → confirm `.dmg` downloads with progress %, verifies SHA-256, and mounts in Finder.
4. Drag `consistently.app` to `/Applications` (Replace), relaunch, and confirm `v1.0.4+5` + habit data intact.
