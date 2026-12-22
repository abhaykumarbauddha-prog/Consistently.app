# Release & Store Submission Guide — Consistently (`0.1.0+1`)

## 1. Local Release Builds

Run inside `app/`:

- **Android APK:** `flutter build apk --release`
- **Android App Bundle (Play Store):** `flutter build appbundle --release`
- **macOS:** `flutter build macos --release`
- **Windows:** `flutter build windows --release` *(must run on Windows)*
- **Linux:** `flutter build linux --release` *(must run on Linux)*

Release mode verification:
- `debugShowCheckedModeBanner: false` is set in [app/lib/app.dart](../app/lib/app.dart).
- Cloud sync (`ENABLE_CLOUD_SYNC`) and AI (`ENABLE_AI`) both default to **`false`**.

---

## 2. App Icons & Splash Screens (Once Artwork Exists)

Place your 1024×1024 source PNG at `app/assets/brand/icon.png`, then add the documented packages via CLI:

```bash
cd app
flutter pub add --dev flutter_launcher_icons flutter_native_splash
```

Configure `flutter_launcher_icons` and `flutter_native_splash` in `pubspec.yaml`, then run:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

*(Not run yet because `assets/brand/icon.png` has not been provided.)*

---

## 3. Signing & CI Secrets (Never Commit Keystores)

### Android Signing
1. Generate an upload keystore locally:
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Add these GitHub repository secrets (**Settings → Secrets and variables → Actions**):
   - `ANDROID_KEYSTORE_BASE64`
   - `ANDROID_KEYSTORE_PASSWORD`
   - `ANDROID_KEY_ALIAS`
   - `ANDROID_KEY_PASSWORD`
3. Keep `upload-keystore.jks` and `android/key.properties` gitignored.

### macOS Signing & Notarization *(Manual — Paid Apple Developer Account Required)*
CI produces an unsigned `consistently-macos.app.zip`. Before public distribution:
1. Sign with your **Developer ID Application** certificate (`codesign --deep --force --options runtime`).
2. Submit for notarization via `xcrun notarytool submit ... --wait`.
3. Staple the ticket: `xcrun stapler staple consistently.app`.

---

## 4. Store Submission Checklists

### Google Play Store *(Paid one-time fee: \$25)*
- [ ] Verify `"Consistently"` name/trademark availability.
- [ ] Upload signed `.aab` (`0.1.0+1`) to Internal Testing first.
- [ ] Complete Data Safety form (offline-only v0.1.0: no data collected or shared).
- [ ] Add Privacy Policy URL (`consistentlyapp.vercel.app/privacy`).
- [ ] Supply screenshots (phone + optional tablet) and feature graphic.

### Apple App Store *(Paid annual fee: \$99/year)*
- [ ] Configure Signing & Capabilities in Xcode.
- [ ] Archive and upload via Xcode Organizer or Transporter.
- [ ] Complete App Privacy Nutrition Label (Data Not Collected for offline v0.1.0).
- [ ] Add TestFlight beta testers before App Review.

### Microsoft Store *(Individual account required)*
- [ ] Package Windows release build as MSIX (e.g., via `msix` package) and submit through Partner Center.
