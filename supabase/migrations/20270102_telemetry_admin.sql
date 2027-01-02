-- Privacy-First Opt-In Telemetry & Live Admin Dashboard Schema
-- Idempotent: safe to run multiple times in Supabase SQL Editor.
-- NEVER stores IP addresses, GPS, personal device names, habits, notes, or mood_logs.

-- 1. Admin allowlist (only users listed here can read telemetry/waitlist metrics)
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;

drop policy if exists "Admins can read own admin row" on public.admin_users;
create policy "Admins can read own admin row"
  on public.admin_users
  for select
  to authenticated
  using (auth.uid() = user_id);

-- Helper: true iff current authenticated user is an admin
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admin_users
    where user_id = auth.uid()
  );
$$;

-- 2. Anonymous active devices (NO IP, NO GPS, NO personal hostname/serial)
create table if not exists public.telemetry_active_devices (
  install_id uuid primary key,
  platform text not null check (platform in ('android', 'ios', 'macos', 'windows', 'linux', 'web')),
  os_version text not null check (char_length(os_version) <= 48),
  device_model text not null check (char_length(device_model) <= 64),
  app_version text not null check (char_length(app_version) <= 32),
  country_code text check (country_code is null or country_code ~ '^[A-Z]{2}$'),
  region text check (region is null or char_length(region) <= 64),
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);

create index if not exists idx_telemetry_active_last_seen
  on public.telemetry_active_devices (last_seen_at desc);

create index if not exists idx_telemetry_active_platform
  on public.telemetry_active_devices (platform);

alter table public.telemetry_active_devices enable row level security;

-- Zero SELECT/INSERT/UPDATE/DELETE for anon or non-admin authenticated users.
-- Edge Function (service_role) performs upserts and opt-out deletes.
drop policy if exists "Admins can read telemetry active devices" on public.telemetry_active_devices;
create policy "Admins can read telemetry active devices"
  on public.telemetry_active_devices
  for select
  to authenticated
  using (public.is_admin());

-- 3. Aggregated daily trends (no granular event logs retained)
create table if not exists public.telemetry_daily_stats (
  stat_date date not null,
  platform text not null check (platform in ('android', 'ios', 'macos', 'windows', 'linux', 'web')),
  country_code text not null default 'ZZ' check (country_code ~ '^[A-Z]{2}$'),
  app_version text not null check (char_length(app_version) <= 32),
  active_devices integer not null default 0 check (active_devices >= 0),
  primary key (stat_date, platform, country_code, app_version)
);

alter table public.telemetry_daily_stats enable row level security;

drop policy if exists "Admins can read telemetry daily stats" on public.telemetry_daily_stats;
create policy "Admins can read telemetry daily stats"
  on public.telemetry_daily_stats
  for select
  to authenticated
  using (public.is_admin());

-- 4. Ensure admins can read waitlist summary metrics (never anon!)
alter table public.waitlist enable row level security;
alter table public.waitlist add column if not exists unsubscribed_at timestamptz;

drop policy if exists "Admins can read waitlist" on public.waitlist;
create policy "Admins can read waitlist"
  on public.waitlist
  for select
  to authenticated
  using (public.is_admin());

-- 5. Admin-only RPCs powering the Live Admin Dashboard
create or replace function public.get_admin_telemetry_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_live_now bigint;
  v_dau bigint;
  v_wau bigint;
  v_mau bigint;
  v_total_devices bigint;
  v_total_waitlist bigint;
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  select count(*) into v_live_now
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '10 minutes';

  select count(*) into v_dau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '24 hours';

  select count(*) into v_wau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '7 days';

  select count(*) into v_mau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '30 days';

  select count(*) into v_total_devices
  from public.telemetry_active_devices;

  select count(*) into v_total_waitlist
  from public.waitlist
  where unsubscribed_at is null;

  return jsonb_build_object(
    'live_now', v_live_now,
    'dau_24h', v_dau,
    'wau_7d', v_wau,
    'mau_30d', v_mau,
    'total_devices', v_total_devices,
    'total_waitlist', v_total_waitlist
  );
end;
$$;

create or replace function public.get_admin_os_breakdown()
returns table (platform text, device_count bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  return query
  select d.platform, count(*)::bigint as device_count
  from public.telemetry_active_devices d
  group by d.platform
  order by device_count desc;
end;
$$;

create or replace function public.get_admin_version_breakdown()
returns table (app_version text, device_count bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  return query
  select d.app_version, count(*)::bigint as device_count
  from public.telemetry_active_devices d
  group by d.app_version
  order by device_count desc;
end;
$$;

create or replace function public.get_admin_geo_breakdown()
returns table (country_code text, region text, device_count bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  return query
  select
    coalesce(d.country_code, 'ZZ') as country_code,
    coalesce(d.region, 'Unknown') as region,
    count(*)::bigint as device_count
  from public.telemetry_active_devices d
  group by coalesce(d.country_code, 'ZZ'), coalesce(d.region, 'Unknown')
  order by device_count desc
  limit 50;
end;
$$;

create or replace function public.get_admin_device_models()
returns table (device_model text, platform text, device_count bigint, live_count bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  return query
  select
    d.device_model,
    d.platform,
    count(*)::bigint as device_count,
    count(*) filter (where d.last_seen_at >= now() - interval '10 minutes')::bigint as live_count
  from public.telemetry_active_devices d
  group by d.device_model, d.platform
  order by device_count desc
  limit 50;
end;
$$;

-- 6. Enable Supabase Realtime publication on telemetry_active_devices
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'telemetry_active_devices'
  ) then
    alter publication supabase_realtime add table public.telemetry_active_devices;
  end if;
end $$;
