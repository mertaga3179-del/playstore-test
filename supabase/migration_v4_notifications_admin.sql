-- =============================================================================
-- BetaKilit — Migration v4: Sistem Bildirimleri (FCM), Uygulama İçi Bildirim
-- Kutusu, Sürüm Kontrolü (app_config), Kişiye Özel Keşfet Çarpanı ve Admin
-- Denetim Kaydı (admin_audit_logs).
--
-- Çalıştırma sırası:
--   1. supabase/schema.sql
--   2. supabase/moderation_patch.sql
--   3. supabase/migration_v3_6_10.sql
--   4. supabase/migration_v4_notifications_admin.sql (bu dosya — idempotent)
--
-- Tüm zaman hesapları UTC sunucu saati ile yapılır: (now() at time zone 'utc')
-- =============================================================================

-- =============================================================================
-- 1) USERS: ROL VE KİŞİYE ÖZEL KEŞFET ÇARPANI KOLONLARI + İSTEMCİ KORUMASI
-- =============================================================================

alter table public.users
  add column if not exists role text not null default 'user'
    check (role in ('user', 'admin')),
  add column if not exists discover_multiplier numeric(3, 2) not null default 1.00
    check (discover_multiplier between 1.00 and 3.00),
  add column if not exists discover_bonus_daily_cap integer not null default 6
    check (discover_bonus_daily_cap between 0 and 6),
  add column if not exists discover_bonus_expires_at timestamptz;

create or replace function public.protect_user_sensitive_columns()
returns trigger
language plpgsql
as $$
begin
  if current_setting('role', true) in ('authenticated', 'anon') then
    if new.available_points is distinct from old.available_points
       or new.locked_points is distinct from old.locked_points
       or new.trust_score is distinct from old.trust_score
       or new.reputation is distinct from old.reputation
       or new.role is distinct from old.role
       or new.discover_multiplier is distinct from old.discover_multiplier
       or new.discover_bonus_daily_cap is distinct from old.discover_bonus_daily_cap
       or new.discover_bonus_expires_at is distinct from old.discover_bonus_expires_at then
      raise exception 'Sensitive user columns can only be updated by server RPCs or admin functions';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_user_sensitive_columns on public.users;
create trigger trg_protect_user_sensitive_columns
  before update on public.users
  for each row execute function public.protect_user_sensitive_columns();

revoke update (
  available_points,
  locked_points,
  trust_score,
  reputation,
  role,
  discover_multiplier,
  discover_bonus_daily_cap,
  discover_bonus_expires_at
) on public.users from anon, authenticated;

-- =============================================================================
-- 2) PUSH TOKENS (FCM CİHAZ JETONLARI)
-- =============================================================================

create table if not exists public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  fcm_token text not null unique check (char_length(trim(fcm_token)) >= 20),
  platform text not null default 'android' check (platform in ('android', 'ios', 'web')),
  app_version text not null default '0.1.0',
  updated_at timestamptz not null default (now() at time zone 'utc')
);

create index if not exists idx_push_tokens_user_id
  on public.push_tokens (user_id, updated_at desc);

alter table public.push_tokens enable row level security;

drop policy if exists push_tokens_select_self on public.push_tokens;
create policy push_tokens_select_self on public.push_tokens
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists push_tokens_insert_self on public.push_tokens;
create policy push_tokens_insert_self on public.push_tokens
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists push_tokens_update_self on public.push_tokens;
create policy push_tokens_update_self on public.push_tokens
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists push_tokens_delete_self on public.push_tokens;
create policy push_tokens_delete_self on public.push_tokens
  for delete to authenticated
  using (user_id = auth.uid());

-- =============================================================================
-- 3) NOTIFICATIONS (UYGULAMA İÇİ ZİL KUTUSU)
-- =============================================================================

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  channel text not null check (channel in ('group', 'update', 'campaign')),
  title text not null check (char_length(trim(title)) >= 1),
  body text not null check (char_length(trim(body)) >= 1),
  route text not null default 'discover',
  data jsonb not null default '{}'::jsonb,
  is_read boolean not null default false,
  created_at timestamptz not null default (now() at time zone 'utc')
);

create index if not exists idx_notifications_user_created
  on public.notifications (user_id, created_at desc);

create index if not exists idx_notifications_user_unread
  on public.notifications (user_id, is_read)
  where is_read = false;

alter table public.notifications enable row level security;

drop policy if exists notifications_select_self on public.notifications;
create policy notifications_select_self on public.notifications
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists notifications_update_read_self on public.notifications;
create policy notifications_update_read_self on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- İstemci doğrudan bildirim ekleyemez veya silemez; yalnızca is_read güncelleyebilir.
revoke insert, delete on public.notifications from anon, authenticated;
revoke update on public.notifications from anon, authenticated;
grant update (is_read) on public.notifications to authenticated;

create or replace function public.protect_notification_columns()
returns trigger
language plpgsql
as $$
begin
  if current_setting('role', true) in ('authenticated', 'anon') then
    if new.user_id is distinct from old.user_id
       or new.channel is distinct from old.channel
       or new.title is distinct from old.title
       or new.body is distinct from old.body
       or new.route is distinct from old.route
       or new.data is distinct from old.data
       or new.created_at is distinct from old.created_at then
      raise exception 'Only is_read can be updated by clients on notifications';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_notification_columns on public.notifications;
create trigger trg_protect_notification_columns
  before update on public.notifications
  for each row execute function public.protect_notification_columns();

-- =============================================================================
-- 4) NOTIFICATION PREFERENCES (KANAL BAZLI BİLDİRİM TERCİHLERİ)
-- =============================================================================

create table if not exists public.notification_preferences (
  user_id uuid primary key references public.users (id) on delete cascade,
  group_reminders boolean not null default true,
  app_updates boolean not null default true,
  campaigns boolean not null default true,
  updated_at timestamptz not null default (now() at time zone 'utc')
);

alter table public.notification_preferences enable row level security;

drop policy if exists notif_prefs_select_self on public.notification_preferences;
create policy notif_prefs_select_self on public.notification_preferences
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists notif_prefs_insert_self on public.notification_preferences;
create policy notif_prefs_insert_self on public.notification_preferences
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists notif_prefs_update_self on public.notification_preferences;
create policy notif_prefs_update_self on public.notification_preferences
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- =============================================================================
-- 5) APP CONFIG (SÜRÜM KONTROLÜ VE ZORUNLU/İSTEĞE BAĞLI GÜNCELLEME)
-- =============================================================================

create table if not exists public.app_config (
  id integer primary key check (id = 1),
  latest_version text not null default '0.1.0',
  min_supported_version text not null default '0.1.0',
  release_notes text not null default '',
  update_url text not null default '',
  updated_at timestamptz not null default (now() at time zone 'utc')
);

insert into public.app_config (id, latest_version, min_supported_version, release_notes, update_url)
values (1, '0.1.0', '0.1.0', '', '')
on conflict (id) do nothing;

alter table public.app_config enable row level security;

drop policy if exists app_config_select_all on public.app_config;
create policy app_config_select_all on public.app_config
  for select to anon, authenticated
  using (id = 1);

revoke insert, update, delete on public.app_config from anon, authenticated;

-- =============================================================================
-- 6) ADMIN AUDIT LOGS (İSTEMCİYE TAMAMEN KAPALI DENETİM DEFTERİ)
-- =============================================================================

create table if not exists public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.users (id) on delete restrict,
  action text not null check (char_length(trim(action)) >= 2),
  target_user_id uuid references public.users (id) on delete set null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default (now() at time zone 'utc')
);

create index if not exists idx_admin_audit_logs_created
  on public.admin_audit_logs (created_at desc);

alter table public.admin_audit_logs enable row level security;
revoke all on public.admin_audit_logs from anon, authenticated;

-- =============================================================================
-- 7) COMPLETE_DISCOVER_APP RPC GÜNCELLEMESİ (KİŞİYE ÖZEL BONUS ÇARPANI)
-- =============================================================================

-- discover_completions.reward_granted kısıtını 1.0x..3.0x (15..45) aralığına genişlet.
do $$
declare
  v_con record;
begin
  for v_con in
    select conname
    from pg_constraint
    where conrelid = 'public.discover_completions'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%reward_granted%'
  loop
    execute format('alter table public.discover_completions drop constraint if exists %I', v_con.conname);
  end loop;
end $$;

alter table public.discover_completions
  add constraint discover_completions_reward_granted_v4_check
    check (reward_granted between 15 and 45);

create or replace function public.complete_discover_app(
  p_app_id uuid,
  p_rating integer,
  p_explore_seconds integer,
  p_feedback_text text default ''
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_today_utc date := (v_now at time zone 'utc')::date;
  v_user public.users%rowtype;
  v_app public.discover_apps%rowtype;
  v_today_count integer;
  v_today_bonus_count integer;
  v_clean_feedback text := trim(coalesce(p_feedback_text, ''));
  v_base_reward integer := 15;
  v_reward integer := 15;
  v_multiplier numeric(3, 2) := 1.00;
  v_bonus_applied boolean := false;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if p_rating < 1 or p_rating > 5 then
    raise exception 'Rating must be between 1 and 5';
  end if;
  if p_explore_seconds < 30 then
    raise exception 'At least 30 seconds of exploration is required';
  end if;
  if char_length(v_clean_feedback) > 0 and char_length(v_clean_feedback) < 10 then
    raise exception 'Written feedback must be at least 10 characters';
  end if;

  -- Kullanıcı satırını kilitle (yarış durumunda günlük limit ve bonus tavanını korur)
  select * into v_user from public.users where id = v_uid for update;
  if not found then
    raise exception 'User profile not found';
  end if;

  select * into v_app from public.discover_apps where id = p_app_id for update;
  if not found or not v_app.is_active then
    raise exception 'Discover app not found or inactive';
  end if;
  if v_app.owner_id = v_uid then
    raise exception 'Cannot complete your own discover app';
  end if;
  if v_app.remaining_slots <= 0 then
    raise exception 'No remaining slots for this app';
  end if;

  if exists (
    select 1 from public.discover_completions
    where user_id = v_uid and app_id = p_app_id
  ) then
    raise exception 'App already completed by this user';
  end if;

  select
    count(*),
    count(*) filter (where reward_granted > v_base_reward)
  into v_today_count, v_today_bonus_count
  from public.discover_completions
  where user_id = v_uid and completed_day_utc = v_today_utc;

  if v_today_count >= 6 then
    raise exception 'Daily discover limit (6) reached';
  end if;

  -- Kişiye özel bonus çarpanı: süresi dolmamışsa ve günlük bonus tavanı aşılmamışsa uygula.
  if v_user.discover_multiplier > 1.00
     and (v_user.discover_bonus_expires_at is null or v_user.discover_bonus_expires_at > v_now)
     and v_today_bonus_count < v_user.discover_bonus_daily_cap then
    v_multiplier := v_user.discover_multiplier;
    v_reward := least(45, greatest(15, round(v_base_reward * v_multiplier)::integer));
    v_bonus_applied := v_reward > v_base_reward;
  end if;

  insert into public.discover_completions (
    user_id, app_id, rating, feedback_text, explore_seconds,
    reward_granted, completed_at, completed_day_utc
  ) values (
    v_uid, p_app_id, p_rating, v_clean_feedback, p_explore_seconds,
    v_reward, v_now, v_today_utc
  );

  update public.discover_apps
    set remaining_slots = remaining_slots - 1,
        is_active = (remaining_slots - 1) > 0
    where id = p_app_id;

  update public.users
    set available_points = available_points + v_reward
    where id = v_uid;

  insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
  values (
    v_uid,
    null,
    v_reward,
    0,
    case when v_bonus_applied then 'discover_app_completed_bonus' else 'discover_app_completed' end
  );

  return jsonb_build_object(
    'reward_granted', v_reward,
    'base_reward', v_base_reward,
    'multiplier_applied', v_multiplier,
    'bonus_applied', v_bonus_applied,
    'completed_today', v_today_count + 1,
    'daily_limit', 6
  );
end;
$$;
