# Optional Sign-In & Accounts — Design Document (Phase 10B)

> **Status:** PARTIALLY IMPLEMENTED (Phase 10B core domain, feature-flagged UI, docs, and `FakeAuthClient` tests complete). Live `supabase_flutter` / `google_sign_in` / `sign_in_with_apple` SDK wiring remains pending console keys and real-device testing (`UNVERIFIED`).
> **Extends:** [SYNC_DESIGN.md](SYNC_DESIGN.md) (Phase 10) for Drift `schemaVersion = 9`.
> **Rule:** Anything not directly tested or verified on a real device/console is marked **`UNVERIFIED`**.

---

## 1. Guest Mode by Default

- **No sign-in screen at first launch.** Onboarding remains strictly local-first (3 skippable screens).
- Every core feature (habits, streaks, heatmaps, Focus Sessions, Goals, Hard Day mode, Milestones, Daily Top 3, Evening Check-in, Exam Mode, Cue/Why prompts, Mood/Energy, reminders, JSON/CSV export) works fully offline without an account.
- Sign-in is strictly **optional**, reachable from **Settings → Account & Sync** (and **hidden completely** when `ENABLE_CLOUD_SYNC=false`).

---

## 2. Authentication Providers

| Provider | Verification / Notes |
|----------|----------------------|
| **Email Magic Link / OTP** | Supported via Supabase Auth (`signInWithOtp`). Prefer **6-digit email OTP** over magic link on desktop/mobile so users never get stuck on deep-link routing issues. |
| **Google Sign-In** | Native ID-token flow on Android, iOS, and macOS via `google_sign_in` (current stable on `pub.dev`: `7.2.0`; supports Android, iOS, macOS, Web — **not** Windows/Linux). Browser-based OAuth fallback (`signInWithOAuth`) for Windows/Linux. |
| **Sign in with Apple** | **Mandatory on iOS (and strongly recommended on macOS)** whenever Google Sign-In is offered. Native flow via `sign_in_with_apple` (`UNVERIFIED` on device — requires paid Apple Developer account & Xcode capability). |

### Apple App Store Review Guideline 4.8 (Login Services) — Verified Exact Text
Source: Apple App Store Review Guidelines, Section 4.8:
> Apps that use a third-party or social login service (such as Facebook Login, Google Sign-In, Log in with X, Sign In with LinkedIn, Login with Amazon, or WeChat Login) to set up or authenticate the user's primary account with the app must also offer as an equivalent option another login service with the following features:
> - the login service limits data collection to the user's name and email address;
> - the login service allows users to keep their email address private as part of setting up their account; and
> - the login service does not collect interactions with your app for advertising purposes without consent.

*(Offering **Sign in with Apple** alongside Google satisfies all three requirements. Apple Relay private emails must be accepted and never assumed to be a real domain.)*

### Google Cloud OAuth Setup (Checklist — `UNVERIFIED` until configured in console)
1. Create OAuth consent screen (External, scopes: `openid`, `email`, `profile` only — no extra scopes).
2. Create **Web application** OAuth Client ID (used as `serverClientId` for Android `google_sign_in` and configured in Supabase Auth → Providers → Google).
3. Create **Android** OAuth Client ID matching `app.consistently.consistently` + release/debug SHA-1 fingerprints.
4. Create **iOS / macOS** OAuth Client ID matching bundle ID + reversed client ID URL scheme in `Info.plist`.
5. Add Supabase callback URL (`https://<project-ref>.supabase.co/auth/v1/callback`) to Google Cloud authorized redirect URIs.

---

## 3. Per-Platform Flows & Redirect / Deep-Link Handling

Verified against `supabase_flutter` and `google_sign_in` documentation on `pub.dev`. Device runtime status is **`UNVERIFIED`** on every platform until tested.

| Platform | Google Flow | Apple Flow | Email OTP / Magic Link | Redirect / Deep-Link | Fallback |
|----------|-------------|------------|------------------------|----------------------|----------|
| **Android** | Native (`google_sign_in` → `signInWithIdToken`) | Not offered (or browser OAuth if desired) | 6-digit OTP (primary) / Magic link | Custom scheme `app.consistently://login-callback` in `AndroidManifest.xml` intent filter (only needed for OAuth/magic link) | Email OTP |
| **iOS** | Native (`google_sign_in` → `signInWithIdToken`) | **Native (`sign_in_with_apple` → `signInWithIdToken`) — required** | 6-digit OTP / Magic link | `CFBundleURLTypes` scheme `app.consistently` in `Info.plist` | Email OTP |
| **macOS** | Native (`google_sign_in` supports macOS) or browser OAuth | Native (`sign_in_with_apple` — `UNVERIFIED`) | 6-digit OTP | Custom URL scheme (`UNVERIFIED` in macOS sandbox) | Email OTP (no redirect needed) |
| **Windows** | Browser-based (`signInWithOAuth` + PKCE) — `google_sign_in` has **no** official Windows support | Not supported natively | 6-digit OTP (primary) | Loopback `http://127.0.0.1:<port>/callback` or custom URI protocol handler (`UNVERIFIED`) | Email OTP |
| **Linux** | Browser-based (`signInWithOAuth` + PKCE) — `google_sign_in` has **no** official Linux support | Not supported natively | 6-digit OTP (primary) | `.desktop` URI handler or loopback `127.0.0.1` (`UNVERIFIED`) | Email OTP |

> **Note:** On `supabase_flutter`, `signInWithIdToken` does **not** require a deep-link redirect because the OS handles the consent popup natively. `signInWithOAuth` uses **PKCE** by default and requires adding the redirect URL to **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs**.

---

## 4. Guest-to-Account Migration & Sign-Out Behavior

### First sign-in (Guest → Account)
1. **Zero data loss & zero duplication:** Every local row already uses a **client-generated UUID `id`**, `created_at`, `updated_at`, and nullable `deleted_at`.
2. Immediately after authentication succeeds:
   - Run **pull-then-push** using the existing `SyncEngine` design (`SYNC_DESIGN.md`).
   - Any remote rows with matching UUIDs resolve by **last-write-wins (server `updated_at`)**.
   - Local-only guest rows are enqueued in `sync_queue` and pushed under the new `auth.uid()`.
   - If the account **already has remote data** from another device, show a one-time confirmation summary: `"Merge local data (N habits) with your account?"` (default: Merge; never silently wipe local data).
3. `mood_logs` are **excluded from automatic cloud upload** per Phase 20 privacy commitments in [PRIVACY.md](PRIVACY.md) (stay local-only unless an explicit opt-in is added later).

### Sign-out
- Calls `supabase.auth.signOut()` and clears the persisted secure session token.
- **Keeps ALL local SQLite data intact** on the device.
- Stops syncing immediately and returns the app cleanly to Guest mode.
- Optional secondary prompt: `"Also erase data from this device?"` (default **No / Keep local data**).

---

## 5. Security

1. **Anon / publishable key only:** Passed via `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...`. **Zero `service_role` keys** anywhere in the repo, app bundle, or CI logs.
2. **PKCE flow:** `Supabase.initialize(..., authOptions: FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce, localStorage: SecureLocalStorage()))`.
3. **Secure token storage (`flutter_secure_storage`):**
   - `supabase_flutter` defaults to **`SharedPreferences` (plain text)**! Override `LocalStorage` with `flutter_secure_storage`:
     - **Android:** Android Keystore (`minSdk >= 23`).
     - **iOS / macOS:** Native Keychain.
     - **Windows:** DPAPI / Windows Credential Manager (`UNVERIFIED` on device).
     - **Linux:** SecretService (`gnome-keyring` / `kwallet` — requires keyring daemon; headless fallback must be documented, `UNVERIFIED`).
4. **Row Level Security (RLS) SQL for every synced table:**
   All tables use `auth.uid() = user_id` for `SELECT`, `INSERT`, `UPDATE`, and `DELETE`, with `ON DELETE CASCADE` on `auth.users(id)`.

```sql
-- Authoritative server timestamp trigger
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- Helper pattern applied to EVERY table below:
--   alter table public.<table> enable row level security;
--   create policy "owner_all" on public.<table>
--     for all using (auth.uid() = user_id)
--     with check (auth.uid() = user_id);

-- 1. habits (Schema v1–v9, includes tiny_target & cue_text)
create table if not exists public.habits (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  icon text not null,
  color text not null,
  category text not null default 'general',
  type text not null check (type in ('yes_no', 'count', 'timed')),
  target_value integer,
  tiny_target integer,
  schedule_type text not null check (schedule_type in ('daily', 'weekdays', 'times_per_week')),
  schedule_days integer[] not null default '{}',
  times_per_week integer,
  reminder_time text,
  why_note text,
  cue_text text,
  sort_order integer not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.habits enable row level security;
create policy "owner_all" on public.habits for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 2. habit_logs (includes tiny)
create table if not exists public.habit_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  date text not null check (date ~ '^\d{4}-\d{2}-\d{2}$'),
  value integer,
  status text not null check (status in ('done', 'skipped', 'frozen')),
  tiny boolean not null default false,
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (habit_id, date)
);
alter table public.habit_logs enable row level security;
create policy "owner_all" on public.habit_logs for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 3. user_settings
create table if not exists public.user_settings (
  user_id uuid not null references auth.users(id) on delete cascade,
  key text not null,
  value text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, key)
);
alter table public.user_settings enable row level security;
create policy "owner_all" on public.user_settings for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 4. focus_sessions (Phase 13)
create table if not exists public.focus_sessions (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid references public.habits(id) on delete set null,
  started_at timestamptz not null,
  planned_seconds integer not null,
  actual_seconds integer,
  status text not null check (status in ('running', 'completed', 'stopped_early')),
  distraction_count integer not null default 0,
  local_date text not null check (local_date ~ '^\d{4}-\d{2}-\d{2}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.focus_sessions enable row level security;
create policy "owner_all" on public.focus_sessions for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 5. goals & 6. goal_habits (Phase 14)
create table if not exists public.goals (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 60),
  notes text,
  target_date text not null check (target_date ~ '^\d{4}-\d{2}-\d{2}$'),
  archived boolean not null default false,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.goals enable row level security;
create policy "owner_all" on public.goals for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create table if not exists public.goal_habits (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  goal_id uuid not null references public.goals(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index if not exists idx_goal_habits_active_unique
  on public.goal_habits (goal_id, habit_id) where deleted_at is null;
alter table public.goal_habits enable row level security;
create policy "owner_all" on public.goal_habits for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 7. hard_days (Phase 15)
create table if not exists public.hard_days (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date text not null check (date ~ '^\d{4}-\d{2}-\d{2}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index if not exists idx_hard_days_active_date
  on public.hard_days (user_id, date) where deleted_at is null;
alter table public.hard_days enable row level security;
create policy "owner_all" on public.hard_days for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 8. habit_milestones (Phase 16)
create table if not exists public.habit_milestones (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  threshold integer not null,
  reward_text text check (reward_text is null or char_length(reward_text) <= 80),
  reached_on text check (reached_on is null or reached_on ~ '^\d{4}-\d{2}-\d{2}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index if not exists idx_habit_milestones_active_unique
  on public.habit_milestones (habit_id, threshold) where deleted_at is null;
alter table public.habit_milestones enable row level security;
create policy "owner_all" on public.habit_milestones for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 9. daily_priorities & 10. evening_checkins (Phase 17)
create table if not exists public.daily_priorities (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date text not null check (date ~ '^\d{4}-\d{2}-\d{2}$'),
  title text not null check (char_length(title) between 1 and 80),
  done boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.daily_priorities enable row level security;
create policy "owner_all" on public.daily_priorities for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create table if not exists public.evening_checkins (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  date text not null check (date ~ '^\d{4}-\d{2}-\d{2}$'),
  blocker text check (blocker is null or blocker in ('tired', 'phone_or_social_media', 'low_motivation', 'too_much_work', 'unexpected_event', 'other')),
  note text check (note is null or char_length(note) <= 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
create unique index if not exists idx_evening_checkins_active_date
  on public.evening_checkins (user_id, date) where deleted_at is null;
alter table public.evening_checkins enable row level security;
create policy "owner_all" on public.evening_checkins for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 11. exam_modes & 12. habit_pauses (Phase 18)
create table if not exists public.exam_modes (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  exam_date text not null check (exam_date ~ '^\d{4}-\d{2}-\d{2}$'),
  start_date text not null check (start_date ~ '^\d{4}-\d{2}-\d{2}$'),
  status text not null check (status in ('active', 'ended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.exam_modes enable row level security;
create policy "owner_all" on public.exam_modes for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create table if not exists public.habit_pauses (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  exam_mode_id uuid not null references public.exam_modes(id) on delete cascade,
  start_date text not null check (start_date ~ '^\d{4}-\d{2}-\d{2}$'),
  end_date text not null check (end_date ~ '^\d{4}-\d{2}-\d{2}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);
alter table public.habit_pauses enable row level security;
create policy "owner_all" on public.habit_pauses for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- NOTE: public.mood_logs (Phase 20) is intentionally NOT created or synced
-- by default to honor our on-device-only privacy promise.
-- Attach the set_updated_at trigger to every table above during migration.
```

---

## 6. Minimum Data Collection & Legal Text Updates

When optional sign-in ships:
- **Profile data requested:** `email`, `display_name`, and `avatar_url` **only**.
- **Privacy Policy (`docs/PRIVACY.md`) update required:**
  - Explain what optional account sign-in stores in Supabase (auth ID, email, name, avatar, and synced habit tables — excluding `mood_logs`).
  - Explain the user's right to export (JSON/CSV) and permanently delete their account and cloud data in-app (DPDP Act 2023 & GDPR Art. 17).
  - State clearly that guest mode sends zero data off-device.
- **Terms of Service (`docs/TERMS.md`, new):**
  - Basic acceptable use, "provided as is" disclaimer, account deletion rights, and contact email.

---

## 7. In-App Account Deletion (Store Policies, DPDP & GDPR)

Required by **Apple App Store Review Guideline 5.1.1(v)**, **Google Play User Data Policy**, **DPDP**, and **GDPR**:
1. Located at **Settings → Account & Sync → Delete account & cloud data** with **double confirmation** and an export-backup reminder.
2. Client sends the authenticated user's JWT to a Supabase Edge Function (`delete-account`), which calls `supabaseAdmin.auth.admin.deleteUser(user.id)` **server-side only** (service key lives only in Edge Function secrets, never in the app).
3. Postgres `ON DELETE CASCADE` deletes all rows owned by `user_id` across all 12 synced tables.
4. Client wipes the local secure token, runs `BackupService.deleteAllData()`, and returns to Guest mode.
5. Also note: for **Sign in with Apple**, the Edge Function should revoke the Apple refresh token (`UNVERIFIED` until Apple Developer keys are configured).

---

## 8. Feature Flag Behavior (`ENABLE_CLOUD_SYNC`)

| Flag Value | Behavior |
|------------|----------|
| `false` (default in v1) | Zero `Supabase.initialize` calls, zero HTTP/network calls, zero auth UI visible in Settings or anywhere else. |
| `true` (opt-in build with `--dart-define`) | Initializes Supabase with PKCE + `SecureLocalStorage`; reveals **Settings → Account & Sync**; guest mode remains default until user taps **Sign in**. |

---

## 9. Manual Test Checklist (Per Platform)

Every item is **`UNVERIFIED`** until executed on a real device/OS:

- [ ] **Android:** Guest mode works offline; `ENABLE_CLOUD_SYNC=false` shows zero login UI; native Google Sign-In works; Email OTP works; guest data merges cleanly without duplicates; sign-out keeps local data; delete account removes cloud + local data; secure storage survives reboot. (`UNVERIFIED`)
- [ ] **iOS:** Native Google Sign-In **and** native Sign in with Apple (including "Hide My Email") work; Apple token revocation works on account deletion; Keychain persists session. (`UNVERIFIED`)
- [ ] **macOS:** Email OTP works; Google/Apple sign-in works or gracefully falls back to Email OTP; Keychain persists session. (`UNVERIFIED`)
- [ ] **Windows:** Browser OAuth PKCE redirect works or gracefully falls back to Email OTP; Credential Manager persists session. (`UNVERIFIED`)
- [ ] **Linux:** Browser OAuth PKCE redirect works or gracefully falls back to Email OTP; SecretService keyring works (and reports clearly if unavailable). (`UNVERIFIED`)

---

## 10. Implementation Plan (Only After Approval)

1. Add `AuthRepository` interface + pure-Dart `AuthState` + `FakeAuthClient` with unit tests.
2. Add `supabase_flutter` & `flutter_secure_storage` via `flutter pub add` behind `ENABLE_CLOUD_SYNC`.
3. Implement `SecureLocalStorage`, `SupabaseAuthRepository`, and `Settings → Account & Sync` UI (hidden when flag is `false`).
4. Implement guest-to-account merge prompt, sign-out flow, and Edge Function spec for `delete-account`.
5. Update `docs/PRIVACY.md` and add `docs/TERMS.md`.
