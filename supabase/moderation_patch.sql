-- =============================================================================
-- BetaKilit — Topluluk Güvenliği / UGC Şikâyet Yaması (Ekleyici)
-- Mevcut `supabase/schema.sql` dosyasından sonra bağımsız olarak çalıştırılır.
-- =============================================================================

do $$ begin
  create type public.report_target_type as enum ('listing', 'feedback', 'user');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.report_status as enum ('open', 'reviewed', 'dismissed');
exception when duplicate_object then null; end $$;

create table if not exists public.content_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.users (id) on delete cascade,
  target_type public.report_target_type not null,
  target_id text not null check (char_length(trim(target_id)) >= 1),
  reason text not null check (char_length(trim(reason)) >= 2),
  details text not null default '' check (char_length(details) <= 500),
  status public.report_status not null default 'open',
  created_at timestamptz not null default (now() at time zone 'utc'),
  unique (reporter_id, target_type, target_id)
);

create index if not exists idx_content_reports_status_created
  on public.content_reports (status, created_at desc);
create index if not exists idx_content_reports_reporter
  on public.content_reports (reporter_id, created_at desc);

alter table public.content_reports enable row level security;

-- Kullanıcı yalnızca kendi adına rapor oluşturabilir ve yalnızca kendi raporlarını okuyabilir.
drop policy if exists content_reports_insert_self on public.content_reports;
create policy content_reports_insert_self on public.content_reports
  for insert to authenticated
  with check (reporter_id = auth.uid() and status = 'open');

drop policy if exists content_reports_select_self on public.content_reports;
create policy content_reports_select_self on public.content_reports
  for select to authenticated
  using (reporter_id = auth.uid());

-- İstemci rolleri raporları güncelleyemez veya silemez (moderasyon yalnızca sunucu/admin).
revoke update, delete on public.content_reports from anon, authenticated;
