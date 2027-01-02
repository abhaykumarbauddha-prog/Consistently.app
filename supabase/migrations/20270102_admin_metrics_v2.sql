-- Phase T2: Admin Metrics v2 (Ingestion Health + IST Today Window)
-- New idempotent migration; never edits 20270102_telemetry_admin.sql.

-- 1. Non-PII edge-function error log for Ingestion Health
create table if not exists public.telemetry_ingestion_errors (
  id bigint generated always as identity primary key,
  error_code text not null check (char_length(error_code) <= 64),
  created_at timestamptz not null default now()
);

create index if not exists idx_telemetry_ingestion_errors_created
  on public.telemetry_ingestion_errors (created_at desc);

alter table public.telemetry_ingestion_errors enable row level security;

drop policy if exists "Admins can read telemetry ingestion errors" on public.telemetry_ingestion_errors;
create policy "Admins can read telemetry ingestion errors"
  on public.telemetry_ingestion_errors
  for select
  to authenticated
  using (public.is_admin());

-- 2. Updated summary RPC with IST today window and ingestion health metrics
create or replace function public.get_admin_telemetry_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_live_now bigint;
  v_today_ist bigint;
  v_dau bigint;
  v_wau bigint;
  v_mau bigint;
  v_total_devices bigint;
  v_total_waitlist bigint;
  v_last_heartbeat timestamptz;
  v_new_24h bigint;
  v_errors_24h bigint;
begin
  if not public.is_admin() then
    raise exception 'Unauthorized' using errcode = '42501';
  end if;

  select count(*) into v_live_now
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '10 minutes';

  -- "Today" defined in IST (Asia/Kolkata)
  select count(*) into v_today_ist
  from public.telemetry_active_devices
  where (last_seen_at at time zone 'Asia/Kolkata')::date
      = (now() at time zone 'Asia/Kolkata')::date;

  select count(*) into v_dau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '24 hours';

  select count(*) into v_wau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '7 days';

  select count(*) into v_mau
  from public.telemetry_active_devices
  where last_seen_at >= now() - interval '30 days';

  select count(*), max(last_seen_at)
  into v_total_devices, v_last_heartbeat
  from public.telemetry_active_devices;

  select count(*) into v_new_24h
  from public.telemetry_active_devices
  where first_seen_at >= now() - interval '24 hours';

  select count(*) into v_errors_24h
  from public.telemetry_ingestion_errors
  where created_at >= now() - interval '24 hours';

  select count(*) into v_total_waitlist
  from public.waitlist
  where unsubscribed_at is null;

  return jsonb_build_object(
    'live_now', v_live_now,
    'today_ist_devices', v_today_ist,
    'dau_24h', v_dau,
    'wau_7d', v_wau,
    'mau_30d', v_mau,
    'total_devices', v_total_devices,
    'total_waitlist', v_total_waitlist,
    'last_heartbeat_at', v_last_heartbeat,
    'new_devices_24h', v_new_24h,
    'edge_errors_24h', v_errors_24h
  );
end;
$$;
