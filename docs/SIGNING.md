# Android Release Signing Guide

Android **refuses to install an update** (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`) if the new APK is signed with a different certificate than the installed app. Consistently uses **one permanent release keystore** for all direct APKs and Play Store builds — debug fallback is disabled for release builds.

> **CRITICAL WARNING:** Never lose your release keystore or passwords, and **never commit them to Git**. If the keystore is lost, it can **never** be recreated and existing Android users will **never** be able to update in place.

---

## 1. Generate Your Permanent Keystore (One-Time)

Run this in a safe folder outside the repo (or inside `app/android/` — `*.jks` is gitignored):

```sh
keytool -genkey -v \
  -keystore upload-keystore.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias consistently
```

Remember the **keystore password**, **key alias** (`consistently`), and **key password**.

### Back it up immediately
Store `upload-keystore.jks` + its passwords in **at least two** secure offline/encrypted places (for example, your password manager + an encrypted offline backup drive).

---

## 2. Configure Local Release Builds

Create `app/android/key.properties` (gitignored):

```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=consistently
storeFile=upload-keystore.jks
```

*(Or export `ANDROID_KEYSTORE_PATH`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, and `ANDROID_KEYSTORE_PASSWORD` in your environment.)*

---

## 3. Configure GitHub Actions Secrets

Encode your keystore to single-line base64 on macOS:

```sh
base64 -i upload-keystore.jks | tr -d '\n' | pbcopy
```

In your GitHub repo → **Settings → Secrets and variables → Actions → New repository secret**, add these **4 exact secrets**:

| Secret Name | Value |
|-------------|-------|
| `ANDROID_KEYSTORE_BASE64` | Base64 output from above |
| `ANDROID_KEYSTORE_PASSWORD` | Your keystore password |
| `ANDROID_KEY_ALIAS` | `consistently` |
| `ANDROID_KEY_PASSWORD` | Your key password |

The release workflow in [.github/workflows/release.yml](file:///Users/abhaykumarbauddha/Consistently.app/.github/workflows/release.yml) **fails immediately** if any of these 4 secrets are missing, and prints the `SHA256:` certificate fingerprint of every built APK via `keytool -printcert -jarfile`.

---

## 4. One-Time Migration for Existing Installs

If you (or early testers) previously installed `v1.0.0`–`v1.0.3` signed with a **debug** or **different** key, Android will reject the first permanently-signed update.

**Tell existing users to do this once:**
1. Open Consistently → **Settings → Export JSON backup** (save to Downloads/Drive).
2. Uninstall the old Consistently app.
3. Install the new release APK signed with your permanent keystore.
4. Open Consistently → **Settings → Import JSON backup** to restore all habits, streaks, goals, and logs.

Every update after that will install seamlessly in place.
