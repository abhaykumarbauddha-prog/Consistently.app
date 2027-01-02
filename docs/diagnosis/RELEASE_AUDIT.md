# Release & Auto-Updater Audit (`PHASE R1`)

**Date:** January 2, 2027  
**Repo / Branch:** `Consistently.app` (`main` @ `3b79e52`, synced with `origin/main`)  
**Scope:** Audit only — zero code changes made.

---

## 1. Repo-Wide Version & Download URL Grep

**Command run (excluding `.git`, `app/build`, `app/.dart_tool`, `Pods`, `.symlinks`, `ephemeral`):**

```text
./version.json:16:      "download_url": "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-android-arm64.apk",
./version.json:24:      "download_url": "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-android-universal.apk",
./version.json:32:      "download_url": "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-macos.dmg",
./version.json:40:      "download_url": "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-windows-x64.zip",
./version.json:48:      "download_url": "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-linux-x64.tar.gz",
./version.json:56:      "download_url": null,
./index.html:403:              <a class="btn btn-primary btn-block" data-link="android" href="https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-android-arm64.apk" rel="noopener noreferrer">Download Android APK</a>
./index.html:416:              <a class="btn btn-primary btn-block" data-link="macos" href="https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-macos.dmg" rel="noopener noreferrer">Download macOS DMG</a>
./index.html:429:              <a class="btn btn-primary btn-block" data-link="windows" href="https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-windows-x64.zip" rel="noopener noreferrer">Download Windows ZIP</a>
./index.html:442:              <a class="btn btn-primary btn-block" data-link="linux" href="https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/download/v1.0.3/consistently-v1.0.3-linux-x64.tar.gz" rel="noopener noreferrer">Download Linux tar.gz</a>
./app/test/features/updater/updater_test.dart:14,18,42,56,58,109,114  (unit test fixtures using '1.0.1')
./app/lib/l10n/app_en.arb:339:  "updatePrivacyNote": "Only fetches consistentlyapp.vercel.app/version.json ..."
./app/lib/l10n/app_hi.arb:256:  "updatePrivacyNote": "केवल consistentlyapp.vercel.app/version.json लाता है ..."
./app/lib/features/updater/domain/update_policy.dart:13:      'https://consistentlyapp.vercel.app/version.json';
./docs/L10N_REVIEW.md:260:  (still mentions consistently.app/version.json in review table)
./supabase/functions/notify-release/index.ts:105:  payload.download_url ?? "https://consistently.app/#download";
./DEPLOY_AND_WAITLIST.md:121:  "download_url": "https://consistently.app/#download",
./app.js:540:    const res = await fetch("./version.json", { cache: "no-store" });
```

**Every hardcoded version / download URL:**
- `index.html:92, 99, 402–442`: hardcoded fallback `v1.0.3` text and `releases/download/v1.0.3/...` links (overwritten at runtime when `app.js` loads `version.json`).
- `app.js:550`: fallback `const version = manifest?.latest_version || "1.0.0";` when `version.json` fetch fails.
- `app/lib/features/updater/domain/update_policy.dart:13`: hardcoded `manifestUrl = 'https://consistentlyapp.vercel.app/version.json'` (changed from `'https://consistently.app/version.json'` in commit `23e95a1`; **older installed binaries `v1.0.0`/`v1.0.1` still hit `consistently.app/version.json`**).
- `app/lib/features/settings/presentation/settings_screen.dart:535`: hardcoded subtitle `'v0.1.0+1 release notes'` on the "What's new" row.
- `supabase/functions/notify-release/index.ts:105`: fallback `"https://consistently.app/#download"`.

---

## 2. Landing Page (`index.html` + `app.js`)

- **Fetch URL & cache mode** ([app.js:538-546](file:///Users/abhaykumarbauddha/Consistently.app/app.js#L538-L546)):
  ```js
  async function loadVersionManifest() {
    try {
      const res = await fetch("./version.json", { cache: "no-store" });
      if (!res.ok) return null;
      return await res.json();
    } catch {
      return null;
    }
  }
  ```
- **Hydration & fallback behavior** ([app.js:548-634](file:///Users/abhaykumarbauddha/Consistently.app/app.js#L548-L634)):
  - If `fetch` fails (`manifest === null`), `version` falls back to `"1.0.0"` (`app.js:550`), `platforms` is `{}` (`app.js:551`), hero CTA `href` falls back to `"#download"` (`app.js:565`), and the static HTML cards in `index.html:400-446` retain their hardcoded `href` (`v1.0.3` links).
  - If `platforms[key]` is missing, the card keeps its static `index.html` `href` and `data-meta` text (`v1.0.3 • Direct install`).
  - If `p.sha256` is missing/null, `[data-checksum-wrap="<os>"]` stays `hidden` (`index.html:404`, `app.js:597`).
  - If `release_notes` is empty or missing, `#whatsNewWrap` stays `hidden` (`app.js:621-633`).

---

## 3. Live Domain Check (`consistentlyapp.vercel.app` vs `consistently.app`)

| URL | HTTP Status | `Cache-Control` | `ETag` | `Age` | `x-vercel-cache` / `Server` | Content / Version Served |
|-----|-------------|-----------------|--------|-------|-----------------------------|--------------------------|
| `https://consistentlyapp.vercel.app/version.json` | `HTTP/2 200` | `public, max-age=0, must-revalidate` | `"b2262be30ea1221711ee0142b90f569d"` | `1013` | `HIT` / `Vercel` | `latest_version: "1.0.3"`, `latest_build: 4`, `v1.0.3` asset URLs |
| `https://consistentlyapp.vercel.app/app.js` | `HTTP/2 200` | `public, max-age=0, must-revalidate` | `"b9d07d237edb9d00c231d15af40e8170"` | `0` | `MISS` / `Vercel` | `19,771` bytes (repo `app.js`) |
| `https://consistentlyapp.vercel.app/` | `HTTP/2 200` | `public, max-age=0, must-revalidate` | `"b3c942f6c636786988fde5d935c6ff61"` | `0` | `MISS` / `Vercel` | `29,257` bytes (new launch `index.html`) |
| `https://consistently.app/version.json` | **`HTTP/2 404`** | `no-store` | *(none)* | *(none)* | `cloudflare` | Cloudflare Pages 404 HTML page |
| `https://consistently.app/app.js` | **`HTTP/2 404`** | `no-store` | *(none)* | *(none)* | `cloudflare` | `1,638` bytes (Cloudflare Pages 404 HTML) |
| `https://consistently.app/` | `HTTP/2 200` | `public, max-age=0, must-revalidate` | *(none)* | *(none)* | `cloudflare` | `3,908` bytes (**completely different Cloudflare Pages site**, NOT this repo!) |

**Do the two domains serve identical content?** **No.** `consistently.app` is served by **Cloudflare Pages** (not Vercel) and hosts an unrelated site (`3,908` bytes on `/`, `404` on `/version.json` and `/app.js`).

---

## 4. `vercel.json`

`ls -la vercel.json` → **`No such file or directory`**.  
There is no `vercel.json` in the repo; Vercel uses default static hosting headers (`Cache-Control: public, max-age=0, must-revalidate`) and deploys on every push to `main` (including `[skip ci]` commits from GitHub Actions, unless ignored in the Vercel dashboard — `UNVERIFIED` without dashboard access).

---

## 5. `release.yml` & `scripts/update_version_json.py`

- **Version & build number derivation:**
  - `version` comes from `RELEASE_TAG` (`${{ github.ref_name }}` stripped of leading `v`, `update_version_json.py:44`).
  - `build_number` is parsed from `app/pubspec.yaml` (`^version:\s*[^\s+]+\+(\d+)\s*$`, `update_version_json.py:30-35`).
  - `flutter build` in `.github/workflows/release.yml` does **not** pass `--build-name` or `--build-number`; Flutter reads `version:` directly from `app/pubspec.yaml`, so they match as long as `pubspec.yaml` is bumped to match the tag before tagging.
- **Asset names, hashes & timing:**
  - `release` job has `needs: [android, macos, windows, linux]` (`release.yml:196`) and runs `softprops/action-gh-release@v2` (`release.yml:223`) **before** `scripts/update_version_json.py` (`release.yml:236-240`).
  - SHA-256 hashes and `size_mb` are computed directly from the downloaded `release-assets/` files (`update_version_json.py:16-26, 61-82`).
  - **Historical defect (fixed in `ea195a5`):** Prior to `ea195a5`, `update_version_json.py` only checked `assets_dir / file_name` (flat path) and silently kept previous `v1.0.1` entries when not found, causing `v1.0.2` and `v1.0.3` auto-commits (`2956d5f`, `399e7e2`) to publish `latest_version: "1.0.3"` with `v1.0.1` download URLs. Now `update_version_json.py` searches recursively (`rglob`) and exits `1` if `updated_count == 0`.
- **Push race / failure handling (`release.yml:242-252`):**
  - Runs `git push origin main` without `git pull --rebase` or retry. If another commit lands on `main` while the 4 platform builds are running (~10 min), `git push origin main` fails (`fetch first` non-fast-forward).

---

## 6. Android Signing (`app/android/app/build.gradle.kts`)

From [build.gradle.kts:10-57](file:///Users/abhaykumarbauddha/Consistently.app/app/android/app/build.gradle.kts#L10-L57):
- Reads `app/android/key.properties` (`hasReleaseKeystore = keystorePropertiesFile.exists()`).
- If `key.properties` exists, uses `signingConfigs.getByName("release")` with `keyAlias`, `keyPassword`, `storeFile`, `storePassword`.
- **Fallback:** If `key.properties` is missing, `release` **silently falls back to `signingConfigs.getByName("debug")`** (lines 48-55).
- In `.github/workflows/release.yml:28-44`, `key.properties` is created **only if `secrets.ANDROID_KEYSTORE_BASE64` is non-empty**; otherwise it logs a warning and builds with the **debug key**. Whether `ANDROID_KEYSTORE_BASE64` is configured in GitHub Secrets is **UNVERIFIED** from local files. *(Note: switching between debug-signed and release-keystore-signed APKs breaks Android in-place updates with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`.)*

---

## 7. `v1.0.3` GitHub Release Asset Verification

All 5 assets listed in `version.json` were downloaded via `curl -sL` and hashed with `shasum -a 256`:

| Platform | `file_name` | HTTP | Bytes | Computed SHA-256 vs `version.json` |
|----------|-------------|------|-------|------------------------------------|
| `android` | `consistently-v1.0.3-android-arm64.apk` | `200` | `31,395,915` | **MATCH** (`e2224088...80955a20`) |
| `android_universal` | `consistently-v1.0.3-android-universal.apk` | `200` | `76,099,159` | **MATCH** (`d383072f...a4d57a6d`) |
| `macos` | `consistently-v1.0.3-macos.dmg` | `200` | `30,835,972` | **MATCH** (`406c25f8...dee1097b`) |
| `windows` | `consistently-v1.0.3-windows-x64.zip` | `200` | `17,783,263` | **MATCH** (`bae32c1d...cef420c4`) |
| `linux` | `consistently-v1.0.3-linux-x64.tar.gz` | `200` | `15,408,559` | **MATCH** (`0c64fb4c...f69d9f4e`) |

*(Also `size_mb` in `version.json` is currently `null` because `version.json` was manually synced in `ea195a5` after `update_version_json.py` missed the artifacts.)*

---

## 8. App Updater Code (`app/lib/features/updater/`)

- **Manifest URL:** `UpdatePolicy.manifestUrl = 'https://consistentlyapp.vercel.app/version.json'` ([update_policy.dart:13](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/domain/update_policy.dart#L13)).
- **Installed version/build:** Read via `PackageInfo.fromPlatform()` (`info.version`, `int.tryParse(info.buildNumber) ?? 0`, [update_controller.dart:109-111](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/presentation/update_controller.dart#L109-L111)).
- **Comparison:** `UpdatePolicy.isUpdateAvailable` ([update_policy.dart:33-46](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/domain/update_policy.dart#L33-L46)) returns `true` if `manifest.latestBuild > currentBuild` OR if parsed `X.Y.Z` `remote > installed`. `shouldNotifyUser` ([update_policy.dart:61-77](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/domain/update_policy.dart#L61-L77)) also requires `skippedVersion?.trim() != manifest.latestVersion.trim()`.
- **Redirects:** Dart `http.Client.get()` and `http.Client.send(http.Request(...))` follow HTTP 301/302/307/308 redirects by default (used by GitHub Releases CDN).
- **HTTPS-only & SHA-256 checks:**
  - `PlatformUpdateArtifact.isHttpsUrl` ([update_manifest.dart:14-20](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/domain/update_manifest.dart#L14-L20)) is enforced on `manifestUrl` ([update_service.dart:61](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/data/update_service.dart#L61)) and `artifact.downloadUrl` ([update_service.dart:114](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/data/update_service.dart#L114)).
  - `UpdateService.verifySha256OrDelete` ([update_service.dart:86-103](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/data/update_service.dart#L86-L103)) verifies 64-char hex SHA-256 before returning the downloaded `File`; deletes the file and throws `UpdateSecurityException` on mismatch.
- **Post-download behavior per platform:**
  - **Android (`direct`):** Calls `MethodChannel('app.consistently/updater')` → `installApk` ([MainActivity.kt:18-40](file:///Users/abhaykumarbauddha/Consistently.app/app/android/app/src/main/kotlin/app/consistently/consistently/MainActivity.kt#L18-L40)) using `FileProvider` + `Intent.ACTION_VIEW`.
  - **Android (non-`direct`) / iOS:** Opens `artifact.storeUrl` externally via `url_launcher`.
  - **macOS:** `Process.run('open', [verifiedFile.path])` (filename fixed to `.dmg` in `ea195a5`, [update_controller.dart:225](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/presentation/update_controller.dart#L225)).
  - **Windows:** `Process.run('explorer', [verifiedFile.path])`.
  - **Linux:** `Process.run('xdg-open', [verifiedFile.path])`.
- **Every error path & user-visible message:**
  - `checkForUpdates` (`fetchManifestIfAllowed`): returns `null` silently on disabled toggle, 24h throttle, non-HTTPS URL, timeout (8s), non-200 HTTP, or JSON parse error. Manual tap in `settings_screen.dart:512-518` shows `l10n.updateUpToDateMessage` (*"You're on the latest version."*) whenever `found == null` — **even if the check actually failed due to network/404/parse error**.
  - `downloadAndInstall`:
    - Missing platform entry → `'No update package listed for $platformKey.'` ([update_controller.dart:173](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/presentation/update_controller.dart#L173))
    - Non-HTTPS `downloadUrl` → `'Refusing to download update over non-HTTPS URL.'`
    - Non-200 download → `'Download failed with status ${streamed.statusCode}.'`
    - User cancel → `'Download cancelled.'`
    - Missing/invalid checksum → `'Missing or invalid SHA-256 checksum in update manifest.'`
    - Checksum mismatch → `'SHA-256 mismatch: expected ..., got .... File deleted.'`
    - Any other exception → `'$err'` shown in red in `_UpdateSheet` ([update_sheet.dart:91-97](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/presentation/update_sheet.dart#L91-L97)).
    - **Silent failure risk:** `installVerifiedArtifact` returns `false` without setting `errorMessage` if `Process.run` exits non-zero or `storeUrl` is invalid/null ([update_controller.dart:208-211](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/updater/presentation/update_controller.dart#L208-L211)).

---

## 9. Ranked Root Causes

### (a) Why the landing page previously showed `v1.0.1`
1. **High confidence (Confirmed):** Prior to commit `ea195a5`, `version.json` on `main` (`399e7e2`, `2956d5f`) contained `v1.0.1` platform entries because `scripts/update_version_json.py` only checked flat `release-assets/<file>` and silently kept old `v1.0.1` entries when artifacts were not found directly there. Currently resolved on `consistentlyapp.vercel.app` (`1.0.3` live).
2. **High confidence (Confirmed):** Visitors opening `https://consistently.app` hit an unrelated Cloudflare Pages site (`404` on `/version.json` and `/app.js`), not this Vercel deployment.

### (b) Why the in-app updater failed
1. **High confidence (Confirmed):** Installed `v1.0.0` / `v1.0.1` binaries had `https://consistently.app/version.json` hardcoded, which returns **`HTTP/2 404`** from Cloudflare Pages; `fetchManifestIfAllowed` failed silently and `settings_screen.dart` showed *"You're on the latest version"* instead of an error.
2. **High confidence (Confirmed):** Between `v1.0.2` and `ea195a5`, `version.json` advertised `latest_version: "1.0.3"` (`latest_build: 4`) while its `download_url` and `sha256` fields still pointed to `v1.0.1`, causing an install-loop / version mismatch.
3. **High confidence (Confirmed):** Prior to `ea195a5`, macOS saved the downloaded `.dmg` with a `.zip` filename (`consistently-1.0.3-macos.zip`), breaking macOS `open`.
4. **Medium confidence (UNVERIFIED — depends on GitHub Secrets):** If `ANDROID_KEYSTORE_BASE64` is unset in GitHub Secrets, CI signs APKs with an ephemeral runner debug key, which Android rejects when updating over a locally signed APK (or across different CI runners).

---

## 10. Manual Checks Needed From You
1. **Vercel Dashboard:** Verify which project/domain is connected to `abhaykumarbauddha-prog/Consistently.app` (`consistentlyapp.vercel.app` vs custom domain `consistently.app`, and whether Ignored Build Step skips `[skip ci]` commits).
2. **Domain / DNS for `consistently.app`:** Confirm whether you own `consistently.app` on Cloudflare Pages or need to point `consistently.app` DNS to Vercel.
3. **GitHub Repo → Settings → Secrets and variables → Actions:** Confirm whether `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` are set.
4. **Device check:** Install `v1.0.3` once on Android & macOS so the new `consistentlyapp.vercel.app/version.json` URL and `.dmg` fix are on-device.

---

## 11. Minimal Fix List (After Your Approval)
1. **Sync remaining `consistently.app` references:** Update `supabase/functions/notify-release/index.ts:105`, `DEPLOY_AND_WAITLIST.md:121`, and `docs/L10N_REVIEW.md:260` (or keep `consistentlyapp.vercel.app` until `consistently.app` DNS is pointed to Vercel).
2. **Fix `release.yml` push race:** Before `git push origin main` in `.github/workflows/release.yml:252`, run `git pull --rebase -X ours origin main` so concurrent commits never block `version.json` auto-updates.
3. **Surface real errors on manual update check & installer failure:** Distinguish offline/HTTP error from "up to date" in `checkForUpdates(manual: true)`, and set `errorMessage` when `installVerifiedArtifact` returns `false`.
4. **Update `settings_screen.dart:535`:** Replace hardcoded `'v0.1.0+1 release notes'` subtitle with the live installed version from `PackageInfo`.
5. **Android signing guarantee:** Fail CI release builds (or warn prominently in release notes) if `ANDROID_KEYSTORE_BASE64` is missing so in-place APK upgrades never break across releases.
