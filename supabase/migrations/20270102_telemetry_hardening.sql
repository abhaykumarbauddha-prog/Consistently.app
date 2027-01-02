-- Phase T3: Telemetry Hardening (Verified Admins + 90-Day Retention)
-- New idempotent migration; never edits earlier migrations.

-- 1. Require email-verified admin accounts in public.is_admin()
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admin_users a
    join auth.users u on u.id = a.user_id
    where a.user_id = auth.uid()
      and u.email_confirmed_at is not null
  );
$$;

-- 2. Enforce strict anon isolation (cannot read or mutate telemetry tables)
revoke all on table public.telemetry_active_devices from anon;
revoke all on table public.telemetry_daily_stats from anon;
revoke all on table public.telemetry_ingestion_errors from anon;
revoke all on table public.admin_users from anon;

-- 3. 90-day retention cleanup (deletes devices not seen in 90 days)
create or replace function public.cleanup_stale_telemetry()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_deleted integer;
begin
  delete from public.telemetry_active_devices
  where last_seen_at < now() - interval '90 days';
  get diagnostics v_deleted = row_count;

  delete from public.telemetry_ingestion_errors
  where created_at < now() - interval '90 days';

  return v_deleted;
end;
$$;

revoke all on function public.cleanup_stale_telemetry() from public, anon, authenticated;

-- 4. Schedule daily cleanup at 03:30 UTC if pg_cron is enabled
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if not exists (
      select 1 from cron.job where jobname = 'cleanup-stale-telemetry-90d'
    ) then
      perform cron.schedule(
        'cleanup-stale-telemetry-90d',
        '30 3 * * *',
        'select public.cleanup_stale_telemetry();'
      );
    end if;
  end if;
end $$;
