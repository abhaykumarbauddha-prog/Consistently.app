-- ============================================================================
-- DEV PROJECT ONLY: Sample Telemetry Seed Script
-- ============================================================================
-- WARNING: Do NOT run this on your production Supabase project if you want
-- clean real-user metrics. Use ONLY on a staging/dev project or clean up
-- immediately with the DELETE statement at the bottom.
-- ============================================================================

INSERT INTO public.telemetry_active_devices (
  install_id, platform, os_version, device_model, app_version,
  country_code, region, first_seen_at, last_seen_at
)
VALUES
  (
    '11111111-1111-4111-8111-111111111101',
    'android', 'Android 15', 'Vivo V2152', '1.0.3+4',
    'IN', 'Uttar Pradesh', now() - interval '2 days', now() - interval '2 minutes'
  ),
  (
    '11111111-1111-4111-8111-111111111102',
    'macos', 'macOS 15.2', 'MacBookAir10,1', '1.0.3+4',
    'IN', 'Delhi', now() - interval '1 day', now() - interval '4 minutes'
  ),
  (
    '11111111-1111-4111-8111-111111111103',
    'windows', 'Windows 10.0', 'Windows 8-core', '1.0.2+3',
    'US', 'California', now() - interval '5 days', now() - interval '6 hours'
  ),
  (
    '11111111-1111-4111-8111-111111111104',
    'linux', 'Ubuntu 24.04', 'Linux', '1.0.3+4',
    'DE', 'Berlin', now() - interval '10 days', now() - interval '3 days'
  )
ON CONFLICT (install_id) DO UPDATE SET
  last_seen_at = EXCLUDED.last_seen_at,
  app_version = EXCLUDED.app_version;

-- Cleanup command (run when finished testing):
-- DELETE FROM public.telemetry_active_devices
-- WHERE install_id IN (
--   '11111111-1111-4111-8111-111111111101',
--   '11111111-1111-4111-8111-111111111102',
--   '11111111-1111-4111-8111-111111111103',
--   '11111111-1111-4111-8111-111111111104'
-- );
