# Telemetry & Crash Reporting Options (Comparison Only)

> **Status:** No third-party analytics, ads, or crash-reporting SDK is installed in **Consistently**. Starting in `v1.0.0+1`, an optional, first-party, **strictly opt-in (default OFF)** anonymous telemetry heartbeat is available for the Live Admin Dashboard.

## Implemented First-Party Option (`v1.0.0+1`)

| Feature | Detail |
|---------|--------|
| **Default state** | **OFF** (`telemetry_enabled = false`). Zero network requests when OFF or when build-time defines are unset. |
| **SDKs added** | None for analytics/ads. Uses `device_info_plus` solely to read coarse OS/model metadata when opted in. |
| **Data sent (only if opted in)** | Random anonymous `install_id` (UUID generated on opt-in), `platform`, coarse `os_version`, generic `device_model` (capped at 64 chars), `app_version`. Approximate `country_code` / `region` derived in-memory from edge headers only. |
| **Never collected** | IP addresses (never logged or stored), GPS/location, personal device hostnames/names, serial numbers, advertising IDs, emails, habits, notes, or `mood_logs`. |
| **Opt-out & deletion** | Turning the toggle OFF cancels timers, deletes the `install_id` row on the server via `DELETE` (`action: "opt_out"`), and clears the local UUID. |
| **Storage & access** | Supabase Postgres with strict RLS (`anon` and normal users have ZERO read access; only `public.admin_users` can view aggregates via RPC). |

## Third-Party Options (Comparison Only — Not Installed)

| Option | Data Collected | Privacy Profile | Cost | Platform Support (Flutter) |
|--------|---------------|-----------------|------|----------------------------|
| **Sentry (`sentry_flutter`)** | Crash stack traces, device/OS version, breadcrumbs (configurable; PII scrubbing supported) | Good when `sendDefaultPii: false` and breadcrumbs stripped; self-hostable | Free tier (5k errors/mo), paid plans after | Android, iOS, macOS, Windows, Linux, Web |
| **PostHog (`posthog_flutter`)** | Custom events, anonymous ID, device/OS metadata | Privacy-friendly, open-source, self-hostable, EU/US cloud | Generous free tier (1M events/mo) | Android, iOS, macOS, Web *(desktop Linux/Windows limited — check before choosing)* |
| **Firebase Crashlytics** | Crash stack traces, installation UUID, OS/device info | Owned by Google; ties into Google Play/Firebase ecosystem | Free | Android, iOS, macOS *(no Windows/Linux)* |
| **None (Local-only default)** | Zero data sent unless user manually taps **Send feedback** or enables opt-in telemetry | Maximum privacy — matches *"offline-first, no account"* promise cleanly | ₹0 / $0 | All platforms |

## Recommendation
Keep **third-party SDKs** out of Consistently. Use the opt-in first-party heartbeat only when you need aggregate platform/version/region visibility, and gather qualitative feedback directly via **Send feedback** (`mailto:`). Add Sentry (strictly opt-in, `sendDefaultPii: false`) only if real crashes are hard to reproduce.
