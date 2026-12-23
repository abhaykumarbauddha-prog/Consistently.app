# Privacy Policy (Draft) — Consistently

**Effective date:** December 22, 2026  
**Applies to:** Consistently app (`v0.1.0+1`) and `consistentlyapp.vercel.app`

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

## 3. Contact

Replace this placeholder with your real support email before App Store / Play Store submission: `support@consistently.app`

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
