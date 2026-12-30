-- Run this once (idempotent — safe to re-run) in your Supabase Dashboard:
-- Project -> SQL Editor -> New query -> Paste & Run

create table if not exists public.waitlist (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  goal text not null default 'all',
  whatsapp text default '',
  source text not null default 'landing_page',
  platform text,
  created_at timestamptz not null default now(),
  unsubscribed_at timestamptz,
  notified_v1_at timestamptz,
  last_notified_version text
);

-- Idempotent column upgrades for existing projects
alter table public.waitlist
  add column if not exists platform text,
  add column if not exists unsubscribed_at timestamptz,
  add column if not exists notified_v1_at timestamptz,
  add column if not exists last_notified_version text;

-- Optional constraint keeping platform values clean when provided
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'waitlist_platform_check'
  ) then
    alter table public.waitlist
      add constraint waitlist_platform_check
      check (
        platform is null
        or lower(platform) in ('android', 'macos', 'windows', 'linux', 'ios')
      );
  end if;
end $$;

-- Prevent duplicate signups (case-insensitive)
create unique index if not exists waitlist_email_lower_idx
  on public.waitlist (lower(email));

-- Index for fast release-alert queries
create index if not exists waitlist_active_notify_idx
  on public.waitlist (last_notified_version)
  where unsubscribed_at is null;

-- Normalize email to lowercase on insert
create or replace function public.normalize_waitlist_email()
returns trigger
language plpgsql
as $$
begin
  new.email := lower(trim(new.email));
  if new.platform is not null then
    new.platform := lower(trim(new.platform));
  end if;
  return new;
end;
$$;

drop trigger if exists trg_normalize_waitlist_email on public.waitlist;
create trigger trg_normalize_waitlist_email
  before insert or update of email, platform on public.waitlist
  for each row
  execute function public.normalize_waitlist_email();

-- Enable Row Level Security (RLS) so visitors CANNOT read other users' data
alter table public.waitlist enable row level security;

-- Strictly INSERT-only for anonymous/authenticated visitors
drop policy if exists "Allow public waitlist signups" on public.waitlist;
create policy "Allow public waitlist signups"
  on public.waitlist
  for insert
  to anon, authenticated
  with check (
    char_length(trim(email)) >= 5
    and email like '%@%.%'
    and unsubscribed_at is null
    and notified_v1_at is null
    and last_notified_version is null
  );

-- Explicitly ensure NO SELECT, UPDATE, or DELETE policies exist for anon.
-- Service role (Edge Functions) handles email dispatch and unsubscribe updates.
