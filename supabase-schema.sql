-- Run this once in your Supabase Dashboard:
-- Project -> SQL Editor -> New query -> Paste & Run

create table if not exists public.waitlist (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  goal text not null default 'all',
  whatsapp text default '',
  source text not null default 'landing_page',
  created_at timestamptz not null default now()
);

-- Prevent duplicate signups (case-insensitive)
create unique index if not exists waitlist_email_lower_idx
  on public.waitlist (lower(email));

-- Enable Row Level Security (RLS) so visitors CANNOT read other users' data
alter table public.waitlist enable row level security;

-- Allow anonymous visitors to INSERT a new waitlist row only
drop policy if exists "Allow public waitlist signups" on public.waitlist;
create policy "Allow public waitlist signups"
  on public.waitlist
  for insert
  to anon, authenticated
  with check (
    char_length(trim(email)) >= 5
    and email like '%@%.%'
  );

-- Note: No SELECT, UPDATE, or DELETE policy is granted to anon.
-- View your waitlist signups anytime inside Supabase -> Table Editor -> waitlist.
