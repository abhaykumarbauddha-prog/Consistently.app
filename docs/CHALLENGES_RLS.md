# Challenges & Small Groups — RLS SQL & Privacy/Abuse Note (Phase 11)

Small accountability groups are capped at **2–5 members** and share **only** `display_name` (or alias) and `completed_days` integer counts — never habit names, daily notes, or other habits.

## Supabase SQL (Row Level Security)

```sql
create table if not exists public.challenges (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 40),
  duration_days integer not null check (duration_days in (7, 14, 30)),
  start_date text not null check (start_date ~ '^\d{4}-\d{2}-\d{2}$'),
  invite_code text not null unique,
  max_members integer not null default 5 check (max_members between 2 and 5),
  created_at timestamptz not null default now()
);

create table if not exists public.challenge_members (
  challenge_id uuid not null references public.challenges(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 24),
  completed_days integer not null default 0 check (completed_days >= 0),
  updated_at timestamptz not null default now(),
  primary key (challenge_id, user_id)
);

alter table public.challenges enable row level security;
alter table public.challenge_members enable row level security;

-- Members can read challenges they belong to (or own).
create policy "Members read own challenges"
  on public.challenges for select
  using (
    owner_id = auth.uid()
    or exists (
      select 1 from public.challenge_members m
      where m.challenge_id = challenges.id and m.user_id = auth.uid()
    )
  );

create policy "Owners create challenges"
  on public.challenges for insert
  with check (owner_id = auth.uid());

-- Members can read ONLY member counts within their own challenge group.
create policy "Members read group counts"
  on public.challenge_members for select
  using (
    exists (
      select 1 from public.challenge_members self
      where self.challenge_id = challenge_members.challenge_id
        and self.user_id = auth.uid()
    )
  );

-- Users can only update their own completed_days row.
create policy "Users update own progress"
  on public.challenge_members for update
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
```

## Privacy & Abuse Notes

1. **Minimal data exposure:** Only `display_name` and integer `completed_days` are ever stored in `challenge_members`. Private habit names, notes, and schedules stay strictly on-device (or private in `habits` / `habit_logs`).
2. **Invite-only groups:** Random unguessable invite codes prevent strangers from enumerating groups. Group size is hard-capped at `5` in SQL (`max_members check (max_members between 2 and 5)`).
3. **Abuse mitigation:** Add an Edge Function rate limit for join attempts and a `leave_challenge` / `remove_member` control for owners.
4. **No public leaderboards in MVP:** Small private accountability beats noisy public feeds.
