# Study Buddy Pact — Design Document (Phase 21)

> **Status:** DESIGN ONLY — no app code, no network code, and no Supabase tables deployed yet.
> **Dependency:** Requires Phase 10 (`ENABLE_CLOUD_SYNC=true`) and an explicit user opt-in.

---

## 1. Product Goal

Let two students (or a tiny pair of 2–5 people) pair up around a single habit or study sprint using **minimum-data accountability**:
- Share **only**: chosen display nickname, pact name, invite code, and daily completed status / completed-day count.
- **Never** share: habit notes, `why_note`, `cue_text`, `mood_logs`, `evening_checkins`, `daily_priorities`, or any unrelated habits.

---

## 2. Privacy & Safety Principles

1. **Opt-in only:** Completely hidden/off when offline or `ENABLE_CLOUD_SYNC=false`.
2. **One-tap leave & revoke:** Either buddy can leave a pact or revoke an invite code immediately. Leaving removes future visibility.
3. **Abuse & spam prevention:**
   - Invite codes are short-lived random tokens (e.g., 8 chars alphanumeric, expiring after 7 days).
   - Rate-limit invite creation and join attempts server-side.
   - No free-text direct messaging or chat in v1 (prevents harassment/moderation burden).
   - Simple "Report / Block buddy" action that immediately breaks the pact and hides the other member.
4. **GDPR / DPDP data deletion:** Deleting a user's account deletes all `pact_members` rows and removes orphaned pacts.

---

## 3. Proposed Supabase Schema (Future, Behind Feature Flag)

```sql
CREATE TABLE public.study_pacts (
  id UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(name) BETWEEN 1 AND 60),
  invite_code TEXT NOT NULL UNIQUE,
  invite_expires_at TIMESTAMPTZ NOT NULL,
  duration_days INT NOT NULL CHECK (duration_days IN (7, 14, 30)),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ NULL
);

CREATE TABLE public.study_pact_members (
  id UUID PRIMARY KEY,
  pact_id UUID NOT NULL REFERENCES public.study_pacts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT NOT NULL CHECK (char_length(display_name) BETWEEN 1 AND 30),
  completed_days INT NOT NULL DEFAULT 0 CHECK (completed_days >= 0),
  last_completed_date TEXT NULL, -- "YYYY-MM-DD"
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (pact_id, user_id)
);
```

### Row Level Security (RLS) outline
- Enable RLS on both tables.
- `study_pacts`: readable only by the owner or members of that pact.
- `study_pact_members`:
  - `SELECT`: visible only to fellow members of the same `pact_id`.
  - `INSERT`: user can only insert rows where `user_id = auth.uid()` and pact has `< 5` members and unexpired `invite_code`.
  - `UPDATE`: user can only update their **own** `completed_days`, `last_completed_date`, and `display_name`.
  - `DELETE`: user can delete their own membership (leave pact); owner can remove members.

---

## 4. Client Architecture (When Approved Later)

- Local-first cache table (only when sync is enabled) — app never blocks on network.
- Feature flag: reuse `ENABLE_CLOUD_SYNC` (plus an explicit in-app Buddy opt-in).
- Push **only** aggregated `completed_days` and `last_completed_date` for the single linked habit.
- Zero `service_role` keys in client code; only publishable anon key via `--dart-define`.

---

## 5. Open Decisions Before Implementation

1. Should a pact allow **2 people strictly** or **2–5 people** (matching Phase 11 groups)?
2. Should nudges be local-only reminders (e.g., `"Check in with your buddy"`) or push notifications via Edge Functions?
3. Exact invite-code expiry window (default proposal: 7 days).
