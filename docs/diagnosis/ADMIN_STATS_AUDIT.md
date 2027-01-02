# Admin Stats & Telemetry End-to-End Audit (`PHASE T1`)

**Date:** January 2, 2027  
**Scope:** Audit only — zero code changes made, zero production queries run.

---

## 1. App (`app/lib/features/telemetry/` & App Startup)

- **Opt-in gate & defaults:**
  - `SettingKeys.telemetryEnabled` defaults to `false` (`rawEnabled == 'true'` in [telemetry_controller.dart:76-77](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/presentation/telemetry_controller.dart#L76-L77)).
  - `TelemetryService` ([telemetry_service.dart:8-16, 29-40](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/data/telemetry_service.dart#L8-L40)) reads compile-time `--dart-define=TELEMETRY_ENDPOINT` and `--dart-define=SUPABASE_ANON_KEY`. If `enabled == false` or `endpointUrl` is not valid HTTPS, `sendHeartbeat` returns `false` with zero network calls.
- **Exact JSON sent** ([telemetry_models.dart](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/domain/telemetry_models.dart) + [telemetry_controller.dart:181-189](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/presentation/telemetry_controller.dart#L181-L189)):
  ```json
  {
    "install_id": "<random UUIDv4 generated on opt-in>",
    "platform": "android|ios|macos|windows|linux",
    "os_version": "<coarse OS version, max 48 chars>",
    "device_model": "<generic model, max 64 chars>",
    "app_version": "<version+build, max 32 chars>"
  }
  ```
- **When it triggers (CRITICAL GAP):**
  - `TelemetryController` (`telemetryControllerProvider`) is **only** watched inside [PrivacyTelemetryCard](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/presentation/privacy_telemetry_card.dart#L14) on `SettingsScreen`.
  - Neither [main.dart](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/main.dart#L1-L8) nor [app.dart](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/app.dart#L1-L31) watches or initializes `telemetryControllerProvider`.
  - **Consequence:** An opted-in user who opens the app and stays on Today/Stats/Calendar sends **zero launch heartbeats** and starts **zero timers** until they open the Settings tab.
  - There is also **no `WidgetsBindingObserver` / `AppLifecycleState.resumed` listener**, so returning from background does not send a heartbeat.
  - Once Settings is opened (or toggled ON), `_startTimer()` runs `Timer.periodic` every 5 minutes (`TelemetrySanitizer.heartbeatInterval`). Network errors are caught and return `false` silently ([telemetry_service.dart:56-59](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/data/telemetry_service.dart#L56-L59)).
  - **Headers note (`UNVERIFIED` against live Gateway):** [telemetry_service.dart:51-52](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/features/telemetry/data/telemetry_service.dart#L51-L52) sends **both** `apikey: sb_publishable_...` and `Authorization: Bearer sb_publishable_...` (unlike `app.js:295-297`, which only sends `Authorization: Bearer` when `apiKey.startsWith("eyJ")`). Whether Supabase Edge Gateway rejects `Authorization: Bearer sb_publishable_...` when JWT verification is off is **`UNVERIFIED`** here.

---

## 2. Edge Function (`supabase/functions/telemetry-heartbeat/index.ts`)

- **Validation** ([index.ts:62-109](file:///Users/abhaykumarbauddha/Consistently.app/supabase/functions/telemetry-heartbeat/index.ts#L62-L109)):
  - Requires valid JSON object, valid UUID `install_id`.
  - `DELETE` or `body.action === "opt_out"` deletes row in `telemetry_active_devices` by `install_id`.
  - `POST` rejects any key not in `ALLOWED_POST_KEYS` (`install_id`, `platform`, `os_version`, `device_model`, `app_version`), validates `platform` against `ALLOWED_PLATFORMS`, sanitizes and truncates text fields.
- **Rate limiting:** None implemented in the Edge Function.
- **`country_code` / `region`:**
  - Derived in-memory from edge headers (`cf-ipcountry` / `x-vercel-ip-country` and `x-vercel-ip-country-region` / `cf-region`, [index.ts:113-126](file:///Users/abhaykumarbauddha/Consistently.app/supabase/functions/telemetry-heartbeat/index.ts#L113-L126)).
  - **Stored** in `telemetry_active_devices.country_code` / `region` and `telemetry_daily_stats.country_code` (`'ZZ'` fallback if null). Never logs or stores IP.
  - **Caveat:** Supabase Edge Functions sit behind Supabase's gateway (`x-sb-edge-region`); if `cf-ipcountry` is not forwarded to Deno, `country_code` and `region` will be `null` / `'ZZ'` (`UNVERIFIED` without inspecting live rows).
- **Writes & error handling:**
  - Upserts `telemetry_active_devices` (`onConflict: "install_id"`, [index.ts:131-150](file:///Users/abhaykumarbauddha/Consistently.app/supabase/functions/telemetry-heartbeat/index.ts#L131-L150)); returns HTTP `500` on error.
  - Updates `telemetry_daily_stats` inline ([index.ts:154-179](file:///Users/abhaykumarbauddha/Consistently.app/supabase/functions/telemetry-heartbeat/index.ts#L154-L179)) — **errors on `telemetry_daily_stats` are not checked and are swallowed silently**.
  - `OPTIONS` returns `jsonResponse({ ok: true }, 204)` ([index.ts:46](file:///Users/abhaykumarbauddha/Consistently.app/supabase/functions/telemetry-heartbeat/index.ts#L46)) — HTTP 204 with a body can throw `TypeError` in strict Fetch runtimes.

---

## 3. Database (`supabase/migrations/20270102_telemetry_admin.sql`)

- **`public.admin_users`** ([lines 6-19](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L6-L19)): `user_id` (PK → `auth.users(id)`), `created_at`. RLS: `authenticated` can `SELECT` only `auth.uid() = user_id`.
- **`public.is_admin()`** ([lines 22-34](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L22-L34)): `SECURITY DEFINER`, `set search_path = public`, returns `exists(select 1 from public.admin_users where user_id = auth.uid())`.
- **`public.telemetry_active_devices`** ([lines 37-63](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L37-L63)):
  - Columns: `install_id` (PK), `platform`, `os_version`, `device_model`, `app_version`, `country_code`, `region`, `first_seen_at`, `last_seen_at`.
  - Indexes: `idx_telemetry_active_last_seen (last_seen_at desc)`, `idx_telemetry_active_platform (platform)`.
  - RLS: `SELECT` only for `authenticated` where `public.is_admin()`. Zero access for `anon` or non-admin users.
  - Realtime: added to `supabase_realtime` publication ([lines 236-249](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L236-L249)).
- **`public.telemetry_daily_stats`** ([lines 66-81](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L66-L81)):
  - Columns: `stat_date`, `platform`, `country_code` (default `'ZZ'`), `app_version`, `active_devices`. PK `(stat_date, platform, country_code, app_version)`.
  - **No triggers or pg_cron jobs** populate it; updated only inline by `telemetry-heartbeat`. **Never queried by any Admin RPC or `admin.js`.**
- **`public.waitlist`** ([lines 84-93](file:///Users/abhaykumarbauddha/Consistently.app/supabase/migrations/20270102_telemetry_admin.sql#L84-L93)): `SELECT` only for `is_admin()`.
- **Which queries return empty and why:**
  - Any `anon` / non-admin `SELECT` on `telemetry_active_devices`, `telemetry_daily_stats`, `waitlist` → returns `[]` due to RLS.
  - All 5 Admin RPCs return `0` / `[]` when `telemetry_active_devices` is empty (no opted-in `v1.0.1+` user has opened Settings while online).

---

## 4. Admin Dashboard (`admin/admin.js`, `admin/index.html`)

- **RPCs called** ([admin.js:146-152](file:///Users/abhaykumarbauddha/Consistently.app/admin/admin.js#L146-L152)):
  1. `get_admin_telemetry_summary` (`live_now`: `last_seen_at >= now() - interval '10 minutes'`, `dau_24h`: `24 hours`, `wau_7d`: `7 days`, `mau_30d`: `30 days`, `total_devices`, `total_waitlist` where `unsubscribed_at is null`)
  2. `get_admin_os_breakdown` (grouped by `platform`)
  3. `get_admin_version_breakdown` (grouped by `app_version`)
  4. `get_admin_geo_breakdown` (grouped by `country_code` `'ZZ'`, `region` `'Unknown'`, limit 50)
  5. `get_admin_device_models` (grouped by `device_model`, `platform`, live 10m + total, limit 50)
- **Timezone handling:** SQL filters use Postgres UTC `now()`; dashboard displays `lastUpdated` using browser local `toLocaleTimeString()` ([admin.js:179](file:///Users/abhaykumarbauddha/Consistently.app/admin/admin.js#L179)). No IST/UTC mismatch in active-window math.
- **Realtime:** Subscribes to `postgres_changes` `*` on `public.telemetry_active_devices` ([admin.js:183-192](file:///Users/abhaykumarbauddha/Consistently.app/admin/admin.js#L183-L192)) and calls `refreshMetrics()`.
- **Error / empty states:**
  - `summary.error` switches to `unauthorizedView` and displays the RPC error ([admin.js:154-166](file:///Users/abhaykumarbauddha/Consistently.app/admin/admin.js#L154-L166)).
  - Errors on `osRes`, `verRes`, `geoRes`, `devRes` are **silently ignored** (`osRes.data || []`, [admin.js:174-177](file:///Users/abhaykumarbauddha/Consistently.app/admin/admin.js#L174-L177)), rendering `"No opt-in data yet."` / `"No matching devices."`.
- **Placeholders / hardcoded / mock numbers:** **None.** All KPI numbers default to `0` (`?? 0`) when RPC returns `0`.

---

## 5. Read-Only Supabase SQL Queries (Run & Paste Output Back)

Run these in **Supabase Dashboard → SQL Editor**:

```sql
-- 1) Row counts across all telemetry, admin, and waitlist tables
SELECT 'admin_users' AS table_name, count(*) AS row_count FROM public.admin_users
UNION ALL
SELECT 'telemetry_active_devices', count(*) FROM public.telemetry_active_devices
UNION ALL
SELECT 'telemetry_daily_stats', count(*) FROM public.telemetry_daily_stats
UNION ALL
SELECT 'waitlist_active', count(*) FROM public.waitlist WHERE unsubscribed_at IS NULL;

-- 2) Latest heartbeats (last 20 devices)
SELECT
  install_id,
  platform,
  os_version,
  device_model,
  app_version,
  country_code,
  region,
  first_seen_at,
  last_seen_at
FROM public.telemetry_active_devices
ORDER BY last_seen_at DESC
LIMIT 20;

-- 3) Distinct install_ids & active window counts
SELECT
  count(DISTINCT install_id) AS distinct_installs,
  count(*) FILTER (WHERE last_seen_at >= now() - interval '10 minutes') AS live_10m,
  count(*) FILTER (WHERE last_seen_at >= now() - interval '24 hours') AS dau_24h,
  count(*) FILTER (WHERE last_seen_at >= now() - interval '7 days') AS wau_7d
FROM public.telemetry_active_devices;

-- 4) Verify your admin user exists in admin_users
SELECT u.email, a.user_id, a.created_at
FROM public.admin_users a
JOIN auth.users u ON u.id = a.user_id
ORDER BY a.created_at DESC;
```

---

## 6. Metrics That Can Never Represent "Real Installs"
Because telemetry is **strictly opt-in, defaults to OFF**, clears `install_id` on opt-out, and **did not exist in `v1.0.0` (or builds without `--dart-define`)**:
- **Total installs / total users:** `total_devices`, `dau_24h`, `wau_7d`, `mau_30d`, and `live_now` only count **opted-in `v1.0.1+` sessions**, never total installs or offline-only users.
- **Historical `v1.0.0` usage:** Zero `v1.0.0` users can ever appear regardless of opt-in.
- **Reinstalls / opt-out → opt-in cycles:** Generate a **new random UUIDv4** (`_uuid.v4()`), inflating `total_devices` over time if a user toggles OFF and back ON.
- **Geographic breakdown (`country_code` / `region`):** May undercount or show `'ZZ'`/`'Unknown'` if Supabase's gateway strips `cf-ipcountry`.

---

## 7. Ranked Root Causes & Minimal Fix List

### Ranked Root Causes (why dashboard counts stay `0` or underreport)
1. **High confidence (Confirmed):** `telemetryControllerProvider` is **never initialized at app startup or on `AppLifecycleState.resumed`** ([app.dart](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/app.dart), [main.dart](file:///Users/abhaykumarbauddha/Consistently.app/app/lib/main.dart)). Opted-in users who stay on Today/Stats/Calendar send **zero** heartbeats until they open Settings.
2. **High confidence (Confirmed):** Telemetry did not exist in `v1.0.0` and defaults to OFF (`telemetry_enabled = false`), so un-updated or non-opted-in devices never ping.
3. **Medium confidence (`UNVERIFIED` until live test):** `TelemetryService` sends `Authorization: Bearer sb_publishable_...` along with `apikey`; Supabase Edge Gateway may or may not expect a JWT in `Authorization` (whereas `apikey` alone works).
4. **Low confidence (Confirmed minor gap):** `telemetry_daily_stats` upsert errors are swallowed silently in `index.ts:171-179`, and `admin.js` swallows errors on the 4 breakdown RPCs.

### Minimal Fix List (After Your Approval)
1. Initialize `telemetryControllerProvider` in `ConsistentlyApp` (`app.dart`) and add a `WidgetsBindingObserver` so `AppLifecycleState.resumed` calls `sendHeartbeatIfDue()`.
2. Only send `Authorization: Bearer $anonKey` in `TelemetryService` when `anonKey.startsWith('eyJ')` (matching `app.js`), always sending `apikey: anonKey`.
3. Check/log `telemetry_daily_stats` upsert errors in `telemetry-heartbeat/index.ts`, return empty `204` body on `OPTIONS`, and surface breakdown RPC errors in `admin/admin.js`.
4. Label dashboard KPIs clearly as **"Opt-In Active Devices"** (not total installs).
