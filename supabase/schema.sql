-- =============================================================================
-- BetaKilit — Supabase PostgreSQL Şeması, RLS Politikaları ve UTC RPC Taslakları
-- Tüm zaman hesapları UTC sunucu saati ile yapılır: (now() at time zone 'utc')
-- =============================================================================

create extension if not exists pgcrypto;

-- 1) ENUM TÜRLERİ (Dart modelleriyle birebir uyumlu)
do $$ begin
  create type public.verification_mode as enum ('screenshot_ocr', 'sdk_code');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.pool_tier as enum ('community', 'paid');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.session_status as enum (
    'pending_install',
    'active_wait',
    'checkpoint_open',
    'grace_period',
    'forfeited',
    'completed'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.verification_decision as enum ('passed', 'suspicious', 'rejected');
exception when duplicate_object then null; end $$;

-- 2) TABLOLAR

create table if not exists public.users (
  id uuid primary key references auth.users (id) on delete cascade,
  trust_score integer not null default 80 check (trust_score between 0 and 100),
  device_hash text unique,
  available_points integer not null default 0 check (available_points >= 0),
  locked_points integer not null default 0 check (locked_points >= 0),
  created_at timestamptz not null default (now() at time zone 'utc')
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users (id) on delete cascade,
  title text not null check (char_length(trim(title)) >= 2),
  package_name text not null check (char_length(trim(package_name)) >= 3),
  verification_mode public.verification_mode not null default 'screenshot_ocr',
  pool_tier public.pool_tier not null default 'community',
  reward_points integer not null check (reward_points between 20 and 500),
  target_slots integer not null default 18 check (target_slots between 16 and 20),
  is_paused boolean not null default false,
  created_at timestamptz not null default (now() at time zone 'utc')
);

create table if not exists public.test_sessions (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  tester_id uuid not null references public.users (id) on delete cascade,
  status public.session_status not null default 'pending_install',
  grace_used boolean not null default false,
  checkpoint_day integer not null default 1 check (checkpoint_day in (1, 4, 7, 11, 14)),
  started_at timestamptz not null default (now() at time zone 'utc'),
  next_checkpoint_at timestamptz not null default ((now() at time zone 'utc') + interval '12 hours'),
  unique (listing_id, tester_id)
);

create table if not exists public.checkpoints (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.test_sessions (id) on delete cascade,
  day integer not null check (day in (1, 4, 7, 11, 14)),
  dhash text,
  ocr_status text not null default 'pending',
  verification_decision public.verification_decision not null default 'passed',
  reason_code text not null default 'ok',
  feedback_text text not null default '',
  crash_reported text not null default 'none' check (crash_reported in ('none', 'crash', 'freeze')),
  evidence_expires_at timestamptz,
  reviewed_at timestamptz,
  auto_approve_at timestamptz,
  created_at timestamptz not null default (now() at time zone 'utc'),
  unique (session_id, day)
);

-- Değiştirilemez (append-only) puan işlem defteri
create table if not exists public.points_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  session_id uuid references public.test_sessions (id) on delete set null,
  delta_available integer not null default 0,
  delta_locked integer not null default 0,
  reason text not null,
  created_at timestamptz not null default (now() at time zone 'utc')
);

-- 3) İNDEKSLER
create index if not exists idx_users_device_hash on public.users (device_hash) where device_hash is not null;
create index if not exists idx_listings_owner on public.listings (owner_id);
create index if not exists idx_listings_active_pool on public.listings (is_paused, pool_tier, created_at desc);
create index if not exists idx_sessions_listing_status on public.test_sessions (listing_id, status);
create index if not exists idx_sessions_tester_status on public.test_sessions (tester_id, status);
create index if not exists idx_sessions_next_checkpoint on public.test_sessions (next_checkpoint_at)
  where status not in ('forfeited', 'completed');
create index if not exists idx_checkpoints_auto_approve on public.checkpoints (auto_approve_at)
  where reviewed_at is null and auto_approve_at is not null;
create index if not exists idx_checkpoints_evidence_expiry on public.checkpoints (evidence_expires_at)
  where evidence_expires_at is not null;
create index if not exists idx_ledger_user_created on public.points_ledger (user_id, created_at desc);

-- 4) DEĞİŞTİRİLEMEZLİK VE İSTEMCİ KORUMA TETİKLEYİCİLERİ

create or replace function public.prevent_ledger_mutation()
returns trigger
language plpgsql
as $$
begin
  raise exception 'points_ledger is immutable';
end;
$$;

drop trigger if exists trg_points_ledger_immutable on public.points_ledger;
create trigger trg_points_ledger_immutable
  before update or delete on public.points_ledger
  for each row execute function public.prevent_ledger_mutation();

-- İstemci (authenticated/anon) users tablosundaki puan ve güven alanlarını doğrudan değiştiremez.
create or replace function public.protect_user_sensitive_columns()
returns trigger
language plpgsql
as $$
begin
  if current_setting('role', true) in ('authenticated', 'anon') then
    if new.available_points is distinct from old.available_points
       or new.locked_points is distinct from old.locked_points
       or new.trust_score is distinct from old.trust_score then
      raise exception 'available_points, locked_points and trust_score can only be updated by server RPCs';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_user_sensitive_columns on public.users;
create trigger trg_protect_user_sensitive_columns
  before update on public.users
  for each row execute function public.protect_user_sensitive_columns();

-- 5) SATIR BAZLI GÜVENLİK (RLS)

alter table public.users enable row level security;
alter table public.listings enable row level security;
alter table public.test_sessions enable row level security;
alter table public.checkpoints enable row level security;
alter table public.points_ledger enable row level security;

-- users: yalnızca kendi satırını okuyabilir; hassas kolonlar trigger ile kilitlidir.
drop policy if exists users_select_self on public.users;
create policy users_select_self on public.users
  for select to authenticated
  using (id = auth.uid());

-- listings: herkes aktif ilanları okuyabilir; yalnızca sahip kendi ilanını ekler/günceller.
drop policy if exists listings_select_all on public.listings;
create policy listings_select_all on public.listings
  for select to authenticated
  using (true);

drop policy if exists listings_insert_owner on public.listings;
create policy listings_insert_owner on public.listings
  for insert to authenticated
  with check (owner_id = auth.uid());

drop policy if exists listings_update_owner on public.listings;
create policy listings_update_owner on public.listings
  for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

-- test_sessions: testçi kendi oturumlarını, ilan sahibi kendi ilanının oturumlarını okuyabilir.
-- Yazma işlemleri yalnızca SECURITY DEFINER RPC üzerinden yapılır.
drop policy if exists sessions_select_participant on public.test_sessions;
create policy sessions_select_participant on public.test_sessions
  for select to authenticated
  using (
    tester_id = auth.uid()
    or exists (
      select 1 from public.listings l
      where l.id = test_sessions.listing_id and l.owner_id = auth.uid()
    )
  );

-- checkpoints: testçi veya ilan sahibi okuyabilir; doğrudan INSERT/UPDATE kapalıdır (RPC zorunlu).
drop policy if exists checkpoints_select_participant on public.checkpoints;
create policy checkpoints_select_participant on public.checkpoints
  for select to authenticated
  using (
    exists (
      select 1 from public.test_sessions s
      join public.listings l on l.id = s.listing_id
      where s.id = checkpoints.session_id
        and (s.tester_id = auth.uid() or l.owner_id = auth.uid())
    )
  );

-- points_ledger: yalnızca kendi defterini okuyabilir; INSERT/UPDATE/DELETE kapalıdır.
drop policy if exists ledger_select_self on public.points_ledger;
create policy ledger_select_self on public.points_ledger
  for select to authenticated
  using (user_id = auth.uid());

-- Ek savunma katmanı: istemci rolleri hassas puan/güven kolonlarını ve defteri doğrudan yazamaz.
revoke insert, update, delete on public.points_ledger from anon, authenticated;
revoke update (available_points, locked_points, trust_score) on public.users from anon, authenticated;

-- 6) YARDIMCI FONKSİYON: Puan Dilimi (10/15/20/20/35, yuvarlama farkı Gün 14'e)
create or replace function public.compute_checkpoint_points(p_reward integer, p_day integer)
returns integer
language plpgsql
immutable
as $$
declare
  v_d1 integer := (p_reward * 10 + 50) / 100;
  v_d4 integer := (p_reward * 15 + 50) / 100;
  v_d7 integer := (p_reward * 20 + 50) / 100;
  v_d11 integer := (p_reward * 20 + 50) / 100;
begin
  case p_day
    when 1 then return v_d1;
    when 4 then return v_d4;
    when 7 then return v_d7;
    when 11 then return v_d11;
    when 14 then return p_reward - (v_d1 + v_d4 + v_d7 + v_d11);
    else raise exception 'Invalid checkpoint day: %', p_day;
  end case;
end;
$$;

-- 7) UTC SUNUCU SAATLİ RPC FONKSİYONLARI

-- 7a) Teste katılım (12 saatlik ilk kurulum penceresi başlatır)
create or replace function public.join_test_session(p_listing_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_listing public.listings%rowtype;
  v_user public.users%rowtype;
  v_active_count integer;
  v_session_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_listing from public.listings where id = p_listing_id for update;
  if not found then raise exception 'Listing not found'; end if;
  if v_listing.is_paused then raise exception 'Listing is paused'; end if;
  if v_listing.owner_id = v_uid then raise exception 'Cannot join own listing'; end if;

  select * into v_user from public.users where id = v_uid;
  if not found then raise exception 'User profile not found'; end if;

  -- %80 altı güven skoru: ücretli veya yüksek ödüllü ilanlara katılamaz.
  if (v_listing.pool_tier = 'paid' or v_listing.reward_points >= 120) and v_user.trust_score < 80 then
    raise exception 'Trust score below 80 required for high-reward/paid listings';
  end if;

  select count(*) into v_active_count
  from public.test_sessions
  where listing_id = p_listing_id and status not in ('forfeited');

  if v_active_count >= v_listing.target_slots then
    raise exception 'All slots are filled';
  end if;

  insert into public.test_sessions (
    listing_id, tester_id, status, grace_used, checkpoint_day, started_at, next_checkpoint_at
  ) values (
    p_listing_id, v_uid, 'pending_install', false, 1, v_now, v_now + interval '12 hours'
  )
  returning id into v_session_id;

  return v_session_id;
end;
$$;

-- 7b) Kontrol gönderimi (dHash, karar, Gün 7/14 zorunlu QA, 48 saat otomatik onay)
create or replace function public.submit_checkpoint(
  p_session_id uuid,
  p_day integer,
  p_dhash text,
  p_ocr_status text,
  p_decision public.verification_decision,
  p_reason_code text,
  p_feedback_text text default '',
  p_crash_reported text default 'none'
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_session public.test_sessions%rowtype;
  v_listing public.listings%rowtype;
  v_slice integer;
  v_rest integer;
  v_checkpoint_id uuid;
  v_next_day integer;
  v_next_at timestamptz;
  v_opens_at timestamptz;
  v_closes_at timestamptz;
  v_grace_ends_at timestamptz;
  v_used_grace boolean := false;
begin
  if p_decision = 'rejected' then
    raise exception 'Rejected verification cannot be submitted: %', p_reason_code;
  end if;

  select * into v_session from public.test_sessions where id = p_session_id for update;
  if not found or v_session.tester_id <> v_uid then
    raise exception 'Session not found or unauthorized';
  end if;
  if v_session.status in ('forfeited', 'completed') then
    raise exception 'Session is already closed';
  end if;
  if v_session.checkpoint_day <> p_day then
    raise exception 'Expected checkpoint day %, got %', v_session.checkpoint_day, p_day;
  end if;
  if p_day in (7, 14) and char_length(trim(p_feedback_text)) < 20 then
    raise exception 'Feedback of at least 20 characters is required on Day 7 and Day 14';
  end if;

  -- UTC pencere ve 1 kez 12 saatlik telafi hakkı kontrolü
  if p_day = 1 then
    v_opens_at := v_session.started_at;
    v_closes_at := v_session.started_at + interval '12 hours';
    if v_now < v_opens_at or v_now >= v_closes_at then
      raise exception 'Initial install verification window (12h) is closed';
    end if;
  else
    v_opens_at := v_session.started_at + make_interval(days => p_day - 1);
    v_closes_at := v_opens_at + interval '24 hours';
    v_grace_ends_at := v_closes_at + interval '12 hours';
    if v_now < v_opens_at then
      raise exception 'Checkpoint window is not open yet';
    elsif v_now >= v_closes_at then
      if v_session.grace_used or v_now >= v_grace_ends_at then
        raise exception 'Checkpoint window and grace period have expired';
      end if;
      v_used_grace := true;
    end if;
  end if;

  select * into v_listing from public.listings where id = v_session.listing_id;
  v_slice := public.compute_checkpoint_points(v_listing.reward_points, p_day);

  insert into public.checkpoints (
    session_id, day, dhash, ocr_status, verification_decision, reason_code,
    feedback_text, crash_reported, evidence_expires_at,
    reviewed_at, auto_approve_at
  ) values (
    p_session_id, p_day, p_dhash, p_ocr_status, p_decision, p_reason_code,
    trim(p_feedback_text), p_crash_reported, v_now + interval '48 hours',
    case when p_day in (1, 14) then v_now else null end,
    case when p_day in (1, 14) then null else v_now + interval '48 hours' end
  )
  returning id into v_checkpoint_id;

  if p_day = 1 then
    v_rest := v_listing.reward_points - v_slice;
    update public.users
      set available_points = available_points + v_slice,
          locked_points = locked_points + v_rest
      where id = v_uid;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_uid, p_session_id, v_slice, v_rest, 'day1_install_verified');

    v_next_day := 4;
    v_next_at := v_session.started_at + interval '3 days';
    update public.test_sessions
      set status = 'active_wait', checkpoint_day = v_next_day, next_checkpoint_at = v_next_at
      where id = p_session_id;

  elsif p_day = 14 then
    -- Kalan tüm kilitli bakiye (henüz onay bekleyenler dahil) serbest bırakılır ve güven +3.
    v_rest := v_listing.reward_points - coalesce((
      select sum(delta_available) from public.points_ledger
      where session_id = p_session_id and user_id = v_uid
    ), 0);

    update public.checkpoints
      set reviewed_at = v_now, auto_approve_at = null
      where session_id = p_session_id and reviewed_at is null;

    update public.users
      set available_points = available_points + greatest(v_rest, 0),
          locked_points = greatest(locked_points - greatest(v_rest, 0), 0),
          trust_score = least(100, trust_score + 3)
      where id = v_uid;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_uid, p_session_id, greatest(v_rest, 0), -greatest(v_rest, 0), 'day14_completed');

    update public.test_sessions
      set status = 'completed',
          grace_used = grace_used or v_used_grace,
          next_checkpoint_at = v_now
      where id = p_session_id;

  else
    v_next_day := case p_day when 4 then 7 when 7 then 11 else 14 end;
    v_next_at := v_session.started_at + make_interval(days => v_next_day - 1);
    update public.test_sessions
      set status = 'active_wait',
          grace_used = grace_used or v_used_grace,
          checkpoint_day = v_next_day,
          next_checkpoint_at = v_next_at
      where id = p_session_id;
  end if;

  return v_checkpoint_id;
end;
$$;

-- 7c) Geliştirici onay / itiraz RPC (48 saat dolmadan)
create or replace function public.review_checkpoint(p_checkpoint_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_cp public.checkpoints%rowtype;
  v_session public.test_sessions%rowtype;
  v_listing public.listings%rowtype;
  v_slice integer;
begin
  select * into v_cp from public.checkpoints where id = p_checkpoint_id for update;
  if not found or v_cp.reviewed_at is not null then
    raise exception 'Checkpoint not pending review';
  end if;

  select * into v_session from public.test_sessions where id = v_cp.session_id;
  select * into v_listing from public.listings where id = v_session.listing_id;
  if v_listing.owner_id <> v_uid then
    raise exception 'Only the listing owner can review submissions';
  end if;

  v_slice := public.compute_checkpoint_points(v_listing.reward_points, v_cp.day);

  update public.checkpoints
    set reviewed_at = v_now,
        auto_approve_at = null,
        verification_decision = case when p_approve then 'passed' else 'rejected' end
    where id = p_checkpoint_id;

  if p_approve then
    update public.users
      set available_points = available_points + v_slice,
          locked_points = greatest(locked_points - v_slice, 0)
      where id = v_session.tester_id;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_session.tester_id, v_session.id, v_slice, -v_slice, 'developer_approved');
  else
    update public.users
      set locked_points = greatest(locked_points - v_slice, 0)
      where id = v_session.tester_id;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_session.tester_id, v_session.id, 0, -v_slice, 'developer_objected');
  end if;
end;
$$;

-- 7d) Zamanlanmış bakım RPC (pg_cron / Edge Function):
--   1. 48 saati dolan itirazsız kontrolleri otomatik onaylar
--   2. Pencere + telafi süresi aşan oturumlarda kalan kilidi yakar (-12 güven, slot açar)
--   3. 3 günden fazla geciken görevi olan kullanıcının kendi ilanını duraklatır
create or replace function public.run_escrow_maintenance()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := (now() at time zone 'utc');
  v_auto_count integer := 0;
  v_forfeit_count integer := 0;
  v_paused_count integer := 0;
  r record;
  v_slice integer;
  v_locked_left integer;
begin
  -- 1) 48 saat otomatik onay
  for r in
    select c.id as cp_id, c.day, s.id as session_id, s.tester_id, l.reward_points
    from public.checkpoints c
    join public.test_sessions s on s.id = c.session_id
    join public.listings l on l.id = s.listing_id
    where c.reviewed_at is null
      and c.auto_approve_at is not null
      and c.auto_approve_at <= v_now
      and s.status not in ('forfeited', 'completed')
    for update of c
  loop
    v_slice := public.compute_checkpoint_points(r.reward_points, r.day);
    update public.checkpoints
      set reviewed_at = v_now, auto_approve_at = null
      where id = r.cp_id;

    update public.users
      set available_points = available_points + v_slice,
          locked_points = greatest(locked_points - v_slice, 0)
      where id = r.tester_id;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (r.tester_id, r.session_id, v_slice, -v_slice, 'auto_approved_48h');

    v_auto_count := v_auto_count + 1;
  end loop;

  -- 2) 3 günden fazla geciken aktif görevi olan kullanıcıların kendi ilanlarını duraklat
  update public.listings l
    set is_paused = true
    where l.is_paused = false
      and exists (
        select 1 from public.test_sessions s
        where s.tester_id = l.owner_id
          and s.status not in ('forfeited', 'completed')
          and v_now - s.next_checkpoint_at > interval '3 days'
      );
  get diagnostics v_paused_count = row_count;

  -- 3) Pencere + telafi süresi aşan oturumları düşür (kalan kilit yanar, -12 güven, slot açılır)
  for r in
    select s.id as session_id, s.tester_id, s.checkpoint_day, s.grace_used, l.reward_points
    from public.test_sessions s
    join public.listings l on l.id = s.listing_id
    where s.status not in ('forfeited', 'completed')
      and (
        (s.checkpoint_day = 1 and v_now >= s.next_checkpoint_at)
        or (
          s.checkpoint_day > 1
          and v_now >= s.next_checkpoint_at
            + interval '24 hours'
            + case when s.grace_used then interval '0 hours' else interval '12 hours' end
        )
      )
    for update of s
  loop
    v_locked_left := greatest(0, coalesce((
      select sum(delta_locked) from public.points_ledger
      where session_id = r.session_id and user_id = r.tester_id
    ), 0));

    update public.test_sessions set status = 'forfeited' where id = r.session_id;

    update public.users
      set locked_points = greatest(locked_points - v_locked_left, 0),
          trust_score = greatest(0, trust_score - 12)
      where id = r.tester_id;

    if v_locked_left > 0 then
      insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
      values (r.tester_id, r.session_id, 0, -v_locked_left, 'forfeited_missed_window');
    end if;

    v_forfeit_count := v_forfeit_count + 1;
  end loop;

  return jsonb_build_object(
    'ran_at_utc', v_now,
    'auto_approved', v_auto_count,
    'forfeited', v_forfeit_count,
    'listings_paused', v_paused_count
  );
end;
$$;

-- 7e) 48 saati dolan geçici görsel kayıtlarını temizleme RPC
create or replace function public.cleanup_expired_evidence()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := (now() at time zone 'utc');
  v_cleaned integer := 0;
begin
  -- Yalnızca geçici kanıt süresi dolan kayıtları işaretler; dHash ve karar özeti denetim için kalır.
  update public.checkpoints
    set evidence_expires_at = null
    where evidence_expires_at is not null
      and evidence_expires_at <= v_now;
  get diagnostics v_cleaned = row_count;
  return v_cleaned;
end;
$$;

-- 7f) Erken ayrılma RPC (kalan kilitli bakiye yanar, -12 güven, slot yedek havuza açılır)
create or replace function public.leave_test_session(p_session_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_session public.test_sessions%rowtype;
  v_locked_left integer;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_session from public.test_sessions where id = p_session_id for update;
  if not found or v_session.tester_id <> v_uid then
    raise exception 'Session not found or unauthorized';
  end if;
  if v_session.status in ('forfeited', 'completed') then
    return;
  end if;

  v_locked_left := greatest(0, coalesce((
    select sum(delta_locked) from public.points_ledger
    where session_id = p_session_id and user_id = v_uid
  ), 0));

  update public.test_sessions set status = 'forfeited' where id = p_session_id;

  update public.users
    set locked_points = greatest(locked_points - v_locked_left, 0),
        trust_score = greatest(0, trust_score - 12)
    where id = v_uid;

  if v_locked_left > 0 then
    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_uid, p_session_id, 0, -v_locked_left, 'forfeited_left_early');
  end if;
end;
$$;

-- 7g) Hesap silme RPC (yalnızca çağıran kullanıcının oturum, slot ve kişisel verilerini temizler)
-- Mevcut RLS ve REVOKE korumalarını gevşetmez.
create or replace function public.delete_my_account()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_user public.users%rowtype;
  v_closed_sessions integer := 0;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_user from public.users where id = v_uid for update;

  -- 1) Kullanıcının yalnızca kendi aktif oturumlarını kapat (slotlar yedek havuza açılır).
  update public.test_sessions
    set status = 'forfeited',
        next_checkpoint_at = v_now
    where tester_id = v_uid
      and status not in ('forfeited', 'completed');
  get diagnostics v_closed_sessions = row_count;

  -- 2) Geçici kanıt sürelerini ve kişisel geri bildirim metinlerini temizle.
  update public.checkpoints c
    set evidence_expires_at = null,
        feedback_text = ''
    from public.test_sessions s
    where c.session_id = s.id
      and s.tester_id = v_uid;

  -- 3) Kullanıcının kendi ilanlarına yeni alımı durdur.
  update public.listings
    set is_paused = true
    where owner_id = v_uid;

  -- 4) Kalan bakiye varsa denetim defterine düşüp cihaz kilidini ve bakiyeyi sıfırla.
  if found then
    if v_user.available_points > 0 or v_user.locked_points > 0 then
      insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
      values (v_uid, null, -v_user.available_points, -v_user.locked_points, 'account_deleted');
    end if;

    update public.users
      set available_points = 0,
          locked_points = 0,
          device_hash = null
      where id = v_uid;
  end if;

  -- TODO(Supabase Auth Admin / Edge Function):
  -- PostgreSQL RPC `auth.users` tablosunu doğrudan silemez.
  -- `auth.users` kaydını kalıcı kaldırmak için `service_role` anahtarıyla çalışan
  -- bir Edge Function üzerinden `supabase.auth.admin.deleteUser(v_uid)` çağırın.
  return jsonb_build_object(
    'deleted_at_utc', v_now,
    'closed_sessions', v_closed_sessions,
    'auth_user_removal_pending', true
  );
end;
$$;
