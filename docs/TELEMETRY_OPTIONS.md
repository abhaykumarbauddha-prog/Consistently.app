# Telemetry & Crash Reporting Options (Comparison Only)

> **Status:** No analytics or crash-reporting SDK is installed in `Consistently v0.1.0+1`. Review the options below and confirm your choice before adding any SDK.

| Option | Data Collected | Privacy Profile | Cost | Platform Support (Flutter) |
|--------|---------------|-----------------|------|----------------------------|
| **Sentry (`sentry_flutter`)** | Crash stack traces, device/OS version, breadcrumbs (configurable; PII scrubbing supported) | Good when `sendDefaultPii: false` and breadcrumbs stripped; self-hostable | Free tier (5k errors/mo), paid plans after | Android, iOS, macOS, Windows, Linux, Web |
| **PostHog (`posthog_flutter`)** | Custom events, anonymous ID, device/OS metadata | Privacy-friendly, open-source, self-hostable, EU/US cloud | Generous free tier (1M events/mo) | Android, iOS, macOS, Web *(desktop Linux/Windows limited — check before choosing)* |
| **Firebase Crashlytics** | Crash stack traces, installation UUID, OS/device info | Owned by Google; ties into Google Play/Firebase ecosystem | Free | Android, iOS, macOS *(no Windows/Linux)* |
| **None (Local-only v0.1.0)** | Zero data sent unless user manually taps **Send feedback** | Maximum privacy — matches *"offline-first, no account"* promise cleanly | ₹0 / $0 | All platforms |

## Recommendation for v0.1.0 Beta
Ship **v0.1.0** with **None** (keep the opt-in **"Help improve Consistently"** toggle OFF and harmless). Gather feedback directly from your 20–50 waitlist beta users via **Send feedback** (`mailto:`) and WhatsApp/Telegram first. Add Sentry (strictly opt-in, `sendDefaultPii: false`) only if real crashes are hard to reproduce.
