# Telemetry & Admin Security Checklist (`PHASE T3`)

## 1. Admin MFA & Verified Email Setup (Supabase Dashboard)
1. **Verified email enforced in SQL:** `public.is_admin()` in [20270102_telemetry_hardening.sql](../supabase/migrations/20270102_telemetry_hardening.sql) requires `auth.users.email_confirmed_at IS NOT NULL`.
2. **Enable TOTP MFA for Admin:**
   - In Supabase Dashboard → **Authentication → MFA**, enable **TOTP (Authenticator App)**.
   - Enroll your admin account with an authenticator app and require AAL2 (`auth.jwt() ->> 'aal' = 'aal2'`) if desired.

## 2. SQL Role Isolation Verification (Run in Supabase SQL Editor)
```sql
-- Verify anon cannot read telemetry or waitlist tables
BEGIN;
SET LOCAL ROLE anon;
SELECT count(*) FROM public.telemetry_active_devices; -- Expect permission denied / 0 rows
SELECT count(*) FROM public.waitlist;                 -- Expect permission denied
SELECT public.is_admin();                             -- Expect false
SELECT public.get_admin_telemetry_summary();          -- Expect error 42501 Unauthorized
ROLLBACK;

-- Verify 90-day retention function & cron job exist
SELECT proname FROM pg_proc WHERE proname = 'cleanup_stale_telemetry';
```

## 3. Immediate Opt-Out Verification (`curl`)
```sh
# Create test row
curl -sS -X POST "https://rthxhztaptmdaizanzry.supabase.co/functions/v1/telemetry-heartbeat" \
  -H "Content-Type: application/json" \
  -H "apikey: sb_publishable_-iVButmCo-rp3VRjaNm4mw_nagxTb6p" \
  -d '{"install_id":"00000000-0000-4000-8000-000000000099","platform":"android","os_version":"Android 15","device_model":"Test","app_version":"1.0.3+4"}'

# Immediate opt-out DELETE
curl -sS -X DELETE "https://rthxhztaptmdaizanzry.supabase.co/functions/v1/telemetry-heartbeat" \
  -H "Content-Type: application/json" \
  -H "apikey: sb_publishable_-iVButmCo-rp3VRjaNm4mw_nagxTb6p" \
  -d '{"install_id":"00000000-0000-4000-8000-000000000099","action":"opt_out"}'
```
