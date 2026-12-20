# Cloud Sync & Optional Accounts Design (Phase 10)

> **Status:** DESIGN ONLY — awaiting user approval before writing any sync code or adding `supabase_flutter`.

---

## 1. Core Principles

1. **Local-first always:** The entire app works offline with **no account required**. Drift (SQLite) remains the single source of truth for the UI.
2. **Feature-flagged:** Guarded behind `bool enableCloudSync` (`--dart-define=ENABLE_CLOUD_SYNC=true`, default `false`).
3. **Zero secrets in client:** Only the Supabase **anon / publishable key** and Project URL are supplied via `--dart-define` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`). **Never** bundle a `service_role` key in the app or repo.

---

## 2. Authentication (Supabase)

Verified against current `supabase_flutter` docs:
- Initialize in `main.dart` only when `enableCloudSync == true`:
  ```dart
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
    authFlowType: AuthFlowType.pkce,
  );
  ```
- **Email/password:** `supabase.auth.signUp(...)` / `supabase.auth.signInWithPassword(...)`.
- **Google Sign-In:**
  - Android/iOS: native `google_sign_in` → `supabase.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)`.
  - Desktop/fallback: `supabase.auth.signInWithOAuth(OAuthProvider.google, redirectTo: ...)`.
- Sign-out clears the session token while **leaving local SQLite data intact** (user chooses whether to wipe local data).

---

## 3. Sync Model

Already prepared in Phase 1:
- **Client-generated UUID primary keys** (`habits.id`, `habit_logs.id`).
- **`created_at`, `updated_at`, nullable `deleted_at` (soft delete)** on every table.
- **Local calendar day keys (`YYYY-MM-DD`)** on `habit_logs.date`.

### New local table (when Phase 10 is approved)
`sync_queue`:
| Column | Type | Purpose |
|--------|------|---------|
| `id` | `text` PK | UUID |
| `entity_type` | `text` | `'habits'` \| `'habit_logs'` \| `'settings'` |
| `entity_id` | `text` | Row UUID or setting key |
| `operation` | `text` | `'upsert'` \| `'delete'` |
| `payload_json` | `text` | Serialized row snapshot |
| `retry_count` | `int` | Exponential backoff counter |
| `last_error` | `text?` | Diagnostic message |
| `created_at` | `datetime` | Enqueue timestamp |

### Sync cycle (Pull-then-Push)
Triggered on: app start (if signed in), manual "Sync now", and a foreground periodic timer (e.g., every 5 minutes when online).

1. **Pull:**
   - Query remote rows per table where `updated_at > lastPulledAt[table]` (using **server-assigned `updated_at`** via Postgres trigger).
   - For each remote row, compare timestamps with the local row (**last-write-wins per row**):
     - If remote `updated_at > local.updated_at` (or no local row exists), apply remote row locally inside a Drift transaction (including soft-delete `deleted_at`).
     - If local `updated_at > remote.updated_at`, keep local and ensure it stays in `sync_queue`.
   - Advance `lastPulledAt[table]` only after the transaction commits.
2. **Push:**
   - Read oldest queued items from `sync_queue`.
   - Upsert to Supabase using `(id)` / `(user_id, key)` conflict targets.
   - Server `BEFORE UPDATE` trigger sets `updated_at = now()` so server timestamps are authoritative.
   - Delete item from `sync_queue` only after HTTP `2xx`.

---

## 4. Supabase Postgres Schema & Row Level Security (SQL)

```sql
-- Authoritative server timestamp trigger
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- HABITS
create table if not exists public.habits (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  icon text not null,
  color text not null,
  category text not null default 'general',
  type text not null check (type in ('yes_no', 'count', 'timed')),
  target_value integer,
  schedule_type text not null check (schedule_type in ('daily', 'weekdays', 'times_per_week')),
  schedule_days integer[] not null default '{}',
  times_per_week integer,
  reminder_time text,
  why_note text,
  sort_order integer not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create trigger habits_set_updated_at
  before insert or update on public.habits
  for each row execute function public.set_updated_at();

alter table public.habits enable row level security;
create policy "Users manage own habits"
  on public.habits for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- HABIT LOGS
create table if not exists public.habit_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  date text not null check (date ~ '^\d{4}-\d{2}-\d{2}$'),
  value integer,
  status text not null check (status in ('done', 'skipped', 'frozen')),
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (habit_id, date)
);

create trigger habit_logs_set_updated_at
  before insert or update on public.habit_logs
  for each row execute function public.set_updated_at();

alter table public.habit_logs enable row level security;
create policy "Users manage own habit_logs"
  on public.habit_logs for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- USER SETTINGS
create table if not exists public.user_settings (
  user_id uuid not null references auth.users(id) on delete cascade,
  key text not null,
  value text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, key)
);

create trigger user_settings_set_updated_at
  before insert or update on public.user_settings
  for each row execute function public.set_updated_at();

alter table public.user_settings enable row level security;
create policy "Users manage own settings"
  on public.user_settings for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
```

---

## 5. Conflicts, Failures & Retry Behavior

- **Offline / timeout:** Queue items remain intact; UI shows a calm "Offline — changes saved locally" status chip.
- **Exponential backoff:** `retry_count` delays retries (`5s`, `15s`, `45s`, `2m`, `5m` cap). Never loops aggressively.
- **Permanent 4xx errors (e.g., validation failure):** Logged to `sync_queue.last_error` and surfaced to user instead of blocking the entire queue.
- **Unique `(habit_id, date)` collision:** Upsert resolves on `(habit_id, date)` keeping the newer `updated_at` row.

---

## 6. Data & Account Deletion Path (GDPR / DPDP)

1. User triggers **Delete account & cloud data** inside Settings (double confirmation).
2. Client calls a secured Supabase Edge Function (`delete-account`) authenticated with the user's JWT.
3. Edge Function deletes the user from `auth.users` (cascades to `habits`, `habit_logs`, and `user_settings` via `ON DELETE CASCADE`).
4. Client wipes local SQLite via `BackupService.deleteAllData()` and signs out.
5. Export-before-delete prompt reminds the user they can save a JSON backup first.

---

## 7. Implementation Plan (Only After Approval)

1. Add `sync_queue` table + `schemaVersion => 2` migration test.
2. Implement `SyncEngine` against an abstract `SyncRemote` interface.
3. Unit test queue ordering, LWW conflict resolution, soft-delete propagation, retry backoff, and pull-then-push using a **fake remote**.
4. Add `supabase_flutter` behind `enableCloudSync` feature flag.
