# Privacy Policy (Draft) — Consistently

**Effective date:** January 2, 2027  
**Applies to:** Consistently app (`v1.0.0+1`) and `consistently.app` (`consistentlyapp.vercel.app`)

---

## 1. The Consistently App (Offline-First)

- **Local storage only:** All habits, check-ins, notes, streaks, and settings are stored strictly on your device in a local SQLite database.
- **No account required:** You do not need to sign up or share an email address to use Consistently.
- **Zero tracking in v0.1.0:** Consistently includes **no** analytics SDKs, **no** advertising SDKs, **no** crash-reporting SDKs, and makes **no** background network requests.
- **Feature flags OFF:** Optional cloud sync (`ENABLE_CLOUD_SYNC`) and optional AI features (`ENABLE_AI`) are disabled in v0.1.0.
- **Manual backups:** JSON and CSV exports are saved only to the location you choose on your device.
- **Feedback emails:** When you tap **Send feedback**, the app shows you the exact preview (**app version, OS, and language locale only — never habit data**) before opening your email client.
- **Deleting data:** You can permanently erase all local data anytime via **Settings → Delete all data** (double confirmation).

## 2. The Waitlist Landing Page (`consistentlyapp.vercel.app`)

- If you voluntarily join the beta waitlist on the website, we store only:
  - Email address (required)
  - Primary habit goal you select
  - Optional WhatsApp number (if you provide it for beta invites)
- Waitlist entries are stored in Supabase with Row Level Security (`INSERT`-only for visitors; nobody else can read your entry).
- To request deletion of your waitlist entry, reply to your beta invite email or contact the developer.

## 3. Optional Anonymous Telemetry (Opt-In, Default OFF)

Consistently includes **no** third-party analytics, advertising, or crash-reporting SDKs. Starting in `v1.0.0+1`, you may optionally turn on **Share anonymous usage stats** in **Settings → Privacy & Telemetry** to help improve platform support.

- **Default OFF:** Telemetry is disabled by default. When OFF (or when builds omit the telemetry endpoint), the app makes **zero** network requests.
- **Exact data sent (only when you opt in):**
  - `install_id`: a random anonymous UUID generated locally only when you enable the toggle (never tied to your email, name, or device serial).
  - `platform`: `android`, `ios`, `macos`, `windows`, or `linux`.
  - `os_version`: coarse major/minor version only (e.g., `Android 15`, `macOS 15.2`).
  - `device_model`: generic hardware model only (e.g., `Samsung SM-S918B`, `MacBookAir10,1`, or `Windows 8-core`).
  - `app_version`: installed app version and build number (e.g., `1.0.0+1`).
  - Approximate `country_code` / `region`: derived transiently in memory from incoming edge headers by the Supabase Edge Function.
- **What we NEVER collect or store:**
  - **No IP addresses** (never logged, stored, or returned).
  - No GPS or precise location.
  - No personal device names/hostnames (`UIDevice.name`, `computerName`, `localHostname`), serial numbers, Android IDs, IDFV, or advertising IDs.
  - No habits, goals, check-ins, notes, streaks, identity statements, or `mood_logs`.
- **Preview before sharing:** You can expand **Preview exact data sent** in Settings at any time to inspect the exact JSON payload.
- **Withdrawing consent & deletion:** Toggle **Share anonymous usage stats** OFF at any time. The app immediately stops all heartbeat timers, sends a best-effort `opt_out` delete request to remove your anonymous `install_id` from `telemetry_active_devices`, and clears the local UUID.
- **90-day automatic retention:** Device rows that have not checked in for **90 days** (`last_seen_at < now() - 90 days`) are automatically deleted by a scheduled cleanup job (`cleanup_stale_telemetry()`).
- **Under-18 users:** If you are under 18, please ask a parent or guardian before turning on optional telemetry. The app works identically with telemetry OFF.

## 4. Contact

For privacy requests, data deletion, or questions about this policy: `privacy@consistently.app` (replace with your active inbox before App Store / Play Store submission).

## Mood & energy check-in data (Phase 20)
- Mood and energy logs (`mood_logs`) are personal data.
- They stay strictly **on-device** in the local SQLite database.
- They are **included in JSON backups** (clearly noted in Settings) so you control your own export.
- They are permanently removed by **Delete all data**.
- They are **never** sent to any server or AI feature unless an explicit opt-in is added in a future release.

## Optional Sign-In & Cloud Sync (Phase 10B — behind `ENABLE_CLOUD_SYNC`)
- **Guest mode is the default.** In offline-only builds (`ENABLE_CLOUD_SYNC=false`), zero data leaves your device and no sign-in UI is shown.
- If you explicitly opt into sign-in in a sync-enabled build, we request **only** your email address, display name, and avatar URL from your chosen provider (Email OTP, Google, or Sign in with Apple).
- `mood_logs` remain **strictly on-device** and are excluded from automatic cloud sync.
- You can export your data anytime (JSON/CSV), sign out while keeping local data, or permanently delete your account and cloud data in-app (DPDP Act 2023 & GDPR Art. 17).
