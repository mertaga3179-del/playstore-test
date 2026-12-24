-- =============================================================================
-- BetaKilit — Migration v5: Test Talimatları (test_instructions)
--
-- Çalıştırma sırası:
--   1. supabase/schema.sql
--   2. supabase/moderation_patch.sql
--   3. supabase/migration_v3_6_10.sql
--   4. supabase/migration_v4_notifications_admin.sql
--   5. supabase/migration_v5_test_instructions.sql (bu dosya — idempotent)
-- =============================================================================

alter table public.listings
  add column if not exists test_instructions text;

alter table public.discover_apps
  add column if not exists test_instructions text;
