-- =============================================================================
-- BetaKilit — Migration v3: 6/10 (Orta-Dengeli) Ekonomi, Keşfet, 16 Kişilik
-- Kapalı Beta Grupları, 6 Kademeli Güven Puanı (Reputation), %70 / 3 İhtar,
-- 5 Erişilemiyor Eşiği ve Sunucu Tarafı dHash Tekilliği.
--
-- Çalıştırma sırası:
--   1. supabase/schema.sql
--   2. supabase/moderation_patch.sql
--   3. supabase/migration_v3_6_10.sql (bu dosya — tamamen idempotenttir)
--
-- Tüm zaman hesapları UTC sunucu saati ile yapılır: (now() at time zone 'utc')
-- =============================================================================

-- =============================================================================
-- 1) KULLANICI GÜVEN PUANI (REPUTATION) VE İSTEMCİ KORUMASI
-- =============================================================================

alter table public.users
  add column if not exists reputation integer not null default 100
    check (reputation >= 0);

create or replace function public.protect_user_sensitive_columns()
returns trigger
language plpgsql
as $$
begin
  if current_setting('role', true) in ('authenticated', 'anon') then
    if new.available_points is distinct from old.available_points
       or new.locked_points is distinct from old.locked_points
       or new.trust_score is distinct from old.trust_score
       or new.reputation is distinct from old.reputation then
      raise exception 'available_points, locked_points, trust_score and reputation can only be updated by server RPCs';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_user_sensitive_columns on public.users;
create trigger trg_protect_user_sensitive_columns
  before update on public.users
  for each row execute function public.protect_user_sensitive_columns();

revoke update (available_points, locked_points, trust_score, reputation)
  on public.users from anon, authenticated;

-- 6 kademeli dinamik grup giriş/teminat tablosu (AppEconomy 6/10 ile birebir)
create or replace function public.group_entry_terms(p_rep integer)
returns table (
  tier text,
  entry_points integer,
  refund_points integer,
  fee_points integer,
  can_join boolean
)
language plpgsql
immutable
as $$
begin
  if p_rep >= 200 then
    return query select 'master'::text, 60, 40, 20, true;
  elsif p_rep >= 150 then
    return query select 'verified'::text, 90, 60, 30, true;
  elsif p_rep >= 80 then
    return query select 'reliable'::text, 120, 80, 40, true;
  elsif p_rep >= 60 then
    return query select 'risky'::text, 240, 120, 120, true;
  elsif p_rep >= 20 then
    return query select 'probation'::text, 380, 160, 220, true;
  else
    return query select 'restricted'::text, 0, 0, 0, false;
  end if;
end;
$$;

-- =============================================================================
-- 2) LISTINGS KISIT GÜNCELLEMESİ (6/10 KEŞFET + GRUP UYUMU)
-- =============================================================================

do $$
declare
  v_con record;
begin
  for v_con in
    select conname
    from pg_constraint
    where conrelid = 'public.listings'::regclass
      and contype = 'c'
      and (
        pg_get_constraintdef(oid) ilike '%reward_points%'
        or pg_get_constraintdef(oid) ilike '%target_slots%'
      )
  loop
    execute format('alter table public.listings drop constraint if exists %I', v_con.conname);
  end loop;
end $$;

alter table public.listings
  add constraint listings_reward_points_v3_check
    check (reward_points between 15 and 500),
  add constraint listings_target_slots_v3_check
    check (target_slots between 1 and 20);

-- =============================================================================
-- 3) KEŞFET TABLOLARI (YAYINDAKİ UYGULAMALAR: +15 PUAN, GÜNLÜK 6 LİMİT, 25/HAK)
-- =============================================================================

create table if not exists public.discover_apps (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete set null,
  title text not null check (char_length(trim(title)) >= 2),
  package_name text not null check (
    char_length(trim(package_name)) >= 3
    and package_name not ilike 'com.example.%'
  ),
  play_store_url text not null check (
    play_store_url ilike 'https://play.google.com/%'
    and play_store_url not ilike '%com.example.%'
  ),
  category_key text not null default 'cat.tools',
  description_tr text not null default '',
  description_en text not null default '',
  total_slots integer not null check (total_slots between 1 and 20),
  remaining_slots integer not null check (remaining_slots >= 0 and remaining_slots <= total_slots),
  reward_points integer not null default 15 check (reward_points = 15),
  slot_cost integer not null default 25 check (slot_cost = 25),
  is_active boolean not null default true,
  created_at timestamptz not null default (now() at time zone 'utc')
);

create table if not exists public.discover_completions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  app_id uuid not null references public.discover_apps (id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  feedback_text text not null default '',
  explore_seconds integer not null check (explore_seconds >= 30),
  reward_granted integer not null default 15 check (reward_granted = 15),
  completed_at timestamptz not null default (now() at time zone 'utc'),
  completed_day_utc date not null default ((now() at time zone 'utc')::date),
  unique (user_id, app_id)
);

create index if not exists idx_discover_apps_active
  on public.discover_apps (is_active, remaining_slots desc, created_at desc);
create index if not exists idx_discover_apps_owner
  on public.discover_apps (owner_id, created_at desc);
create index if not exists idx_discover_completions_user_day
  on public.discover_completions (user_id, completed_day_utc);

alter table public.discover_apps enable row level security;
alter table public.discover_completions enable row level security;

drop policy if exists discover_apps_select_auth on public.discover_apps;
create policy discover_apps_select_auth on public.discover_apps
  for select to authenticated
  using (is_active = true or owner_id = auth.uid());

drop policy if exists discover_completions_select_self on public.discover_completions;
create policy discover_completions_select_self on public.discover_completions
  for select to authenticated
  using (user_id = auth.uid());

revoke insert, update, delete on public.discover_apps from anon, authenticated;
revoke insert, update, delete on public.discover_completions from anon, authenticated;

-- 3a) Keşfet'te uygulama yayınla (25 Puan * slots; 15 testçiye, 10 yakım)
create or replace function public.publish_discover_app(
  p_title text,
  p_package_name text,
  p_play_store_url text,
  p_slots integer default 4,
  p_category_key text default 'cat.tools',
  p_description_tr text default '',
  p_description_en text default ''
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_user public.users%rowtype;
  v_cost integer;
  v_app_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if p_slots < 1 or p_slots > 20 then
    raise exception 'Slots must be between 1 and 20';
  end if;
  if p_package_name is null or char_length(trim(p_package_name)) < 3
     or trim(p_package_name) ilike 'com.example.%' then
    raise exception 'Valid non-example package_name is required';
  end if;
  if p_play_store_url is null
     or trim(p_play_store_url) not ilike 'https://play.google.com/%'
     or trim(p_play_store_url) ilike '%com.example.%' then
    raise exception 'Valid Google Play Store URL is required';
  end if;

  v_cost := 25 * p_slots;

  select * into v_user from public.users where id = v_uid for update;
  if not found then
    raise exception 'User profile not found';
  end if;
  if v_user.available_points < v_cost then
    raise exception 'Insufficient points: need %, have %', v_cost, v_user.available_points;
  end if;

  update public.users
    set available_points = available_points - v_cost
    where id = v_uid;

  insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
  values (v_uid, null, -v_cost, 0, 'discover_publish_slots');

  insert into public.discover_apps (
    owner_id, title, package_name, play_store_url, category_key,
    description_tr, description_en, total_slots, remaining_slots,
    reward_points, slot_cost, is_active
  ) values (
    v_uid, trim(p_title), trim(p_package_name), trim(p_play_store_url),
    coalesce(nullif(trim(p_category_key), ''), 'cat.tools'),
    trim(coalesce(p_description_tr, '')),
    trim(coalesce(p_description_en, '')),
    p_slots, p_slots, 15, 25, true
  )
  returning id into v_app_id;

  return v_app_id;
end;
$$;

-- 3b) Keşfet uygulamasını tamamla (günlük 6 limit, tekil tamamlama, atomik +15 Puan)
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
  v_app public.discover_apps%rowtype;
  v_today_count integer;
  v_clean_feedback text := trim(coalesce(p_feedback_text, ''));
  v_reward integer := 15;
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

  -- Kullanıcı satırını kilitle (yarış durumunda günlük limit aşımını önler)
  perform 1 from public.users where id = v_uid for update;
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

  select count(*) into v_today_count
  from public.discover_completions
  where user_id = v_uid and completed_day_utc = v_today_utc;

  if v_today_count >= 6 then
    raise exception 'Daily discover limit (6) reached';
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
  values (v_uid, null, v_reward, 0, 'discover_app_completed');

  return jsonb_build_object(
    'reward_granted', v_reward,
    'completed_today', v_today_count + 1,
    'daily_limit', 6
  );
end;
$$;

-- =============================================================================
-- 4) GRUPLAR (12 AKTİF + 4 YEDEK = 16, 4 AŞAMA, EKSTRA PUAN BASIMI YOK)
-- =============================================================================

do $$ begin
  create type public.beta_group_status as enum ('open', 'setup', 'active', 'completed');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.group_member_role as enum ('active', 'backup');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.group_member_status as enum ('joined', 'evicted', 'left', 'completed');
exception when duplicate_object then null; end $$;

create table if not exists public.beta_groups (
  id uuid primary key default gen_random_uuid(),
  group_number integer generated by default as identity,
  status public.beta_group_status not null default 'open',
  active_seats integer not null default 12 check (active_seats = 12),
  backup_seats integer not null default 4 check (backup_seats = 4),
  setup_deadline_at timestamptz,
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz not null default (now() at time zone 'utc')
);

create table if not exists public.group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.beta_groups (id) on delete cascade,
  user_id uuid not null references public.users (id) on delete cascade,
  app_id uuid not null references public.listings (id) on delete cascade,
  role public.group_member_role not null,
  entry_paid integer not null check (entry_paid > 0),
  refund_amount integer not null check (refund_amount >= 0 and refund_amount <= entry_paid),
  fee_burned integer not null check (fee_burned >= 0 and refund_amount + fee_burned = entry_paid),
  commitments_accepted_at timestamptz not null,
  commitments_version text not null default 'v3',
  setup_verified_at timestamptz,
  strikes integer not null default 0 check (strikes >= 0),
  status public.group_member_status not null default 'joined',
  created_at timestamptz not null default (now() at time zone 'utc'),
  unique (group_id, user_id),
  unique (group_id, app_id)
);

create table if not exists public.group_daily_checks (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.beta_groups (id) on delete cascade,
  member_id uuid not null references public.group_members (id) on delete cascade,
  target_app_id uuid not null references public.listings (id) on delete cascade,
  check_day_utc date not null default ((now() at time zone 'utc')::date),
  verified_at timestamptz not null default (now() at time zone 'utc'),
  unique (member_id, target_app_id, check_day_utc)
);

create index if not exists idx_beta_groups_status
  on public.beta_groups (status, created_at desc);
create index if not exists idx_group_members_group_status
  on public.group_members (group_id, status, role, created_at asc);
create index if not exists idx_group_members_user
  on public.group_members (user_id, status);
create index if not exists idx_group_daily_checks_day
  on public.group_daily_checks (group_id, check_day_utc, member_id);

alter table public.beta_groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_daily_checks enable row level security;

drop policy if exists beta_groups_select_auth on public.beta_groups;
create policy beta_groups_select_auth on public.beta_groups
  for select to authenticated
  using (true);

drop policy if exists group_members_select_auth on public.group_members;
create policy group_members_select_auth on public.group_members
  for select to authenticated
  using (true);

drop policy if exists group_daily_checks_select_participant on public.group_daily_checks;
create policy group_daily_checks_select_participant on public.group_daily_checks
  for select to authenticated
  using (
    exists (
      select 1 from public.group_members gm
      where gm.group_id = group_daily_checks.group_id
        and gm.user_id = auth.uid()
    )
  );

revoke insert, update, delete on public.beta_groups from anon, authenticated;
revoke insert, update, delete on public.group_members from anon, authenticated;
revoke insert, update, delete on public.group_daily_checks from anon, authenticated;

-- 4a) Gruba katılım (reputation >= 20, 5 zorunlu taahhüt, dinamik 6/10 giriş, 12 aktif + 4 yedek)
create or replace function public.join_beta_group(
  p_group_id uuid,
  p_app_id uuid,
  p_commitments_all_accepted boolean,
  p_commitments_version text default 'v3'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := (now() at time zone 'utc');
  v_group public.beta_groups%rowtype;
  v_user public.users%rowtype;
  v_terms record;
  v_joined_count integer;
  v_total_capacity integer;
  v_role public.group_member_role;
  v_member_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if coalesce(p_commitments_all_accepted, false) is not true then
    raise exception 'All 5 mandatory commitments must be accepted';
  end if;

  -- Uygulamanın çağırana ait olduğunu doğrula
  if not exists (
    select 1 from public.listings
    where id = p_app_id and owner_id = v_uid
  ) then
    raise exception 'App not found or not owned by caller';
  end if;

  select * into v_group from public.beta_groups where id = p_group_id for update;
  if not found then
    raise exception 'Group not found';
  end if;
  if v_group.status <> 'open' then
    raise exception 'Group is not open for enrollment';
  end if;

  select * into v_user from public.users where id = v_uid for update;
  if not found then
    raise exception 'User profile not found';
  end if;

  select * into v_terms from public.group_entry_terms(v_user.reputation);
  if not v_terms.can_join then
    raise exception 'Reputation below 20: group entry restricted';
  end if;
  if v_user.available_points < v_terms.entry_points then
    raise exception 'Insufficient points: need %, have %', v_terms.entry_points, v_user.available_points;
  end if;

  v_total_capacity := v_group.active_seats + v_group.backup_seats; -- 16
  select count(*) into v_joined_count
  from public.group_members
  where group_id = p_group_id and status = 'joined';

  if v_joined_count >= v_total_capacity then
    raise exception 'Group is already full';
  end if;

  if v_joined_count < v_group.active_seats then
    v_role := 'active';
  else
    v_role := 'backup';
  end if;

  update public.users
    set available_points = available_points - v_terms.entry_points,
        locked_points = locked_points + v_terms.refund_points
    where id = v_uid;

  insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
  values (v_uid, null, -v_terms.entry_points, v_terms.refund_points, 'group_entry_paid');

  insert into public.group_members (
    group_id, user_id, app_id, role,
    entry_paid, refund_amount, fee_burned,
    commitments_accepted_at, commitments_version, status
  ) values (
    p_group_id, v_uid, p_app_id, v_role,
    v_terms.entry_points, v_terms.refund_points, v_terms.fee_points,
    v_now, coalesce(nullif(trim(p_commitments_version), ''), 'v3'), 'joined'
  )
  returning id into v_member_id;

  if v_joined_count + 1 >= v_total_capacity then
    update public.beta_groups
      set status = 'setup',
          setup_deadline_at = v_now + interval '48 hours'
      where id = p_group_id;
  end if;

  return jsonb_build_object(
    'member_id', v_member_id,
    'role', v_role,
    'tier', v_terms.tier,
    'entry_paid', v_terms.entry_points,
    'refund_amount', v_terms.refund_points,
    'fee_burned', v_terms.fee_points,
    'group_status', case when v_joined_count + 1 >= v_total_capacity then 'setup' else 'open' end
  );
end;
$$;

-- 4b) Gruptan ayrılma (başlamadan: iade döner, hizmet yanar, -10 GP; aktif: tüm giriş yanar, -25 GP)
create or replace function public.leave_beta_group(p_group_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_group public.beta_groups%rowtype;
  v_member public.group_members%rowtype;
  v_refund_returned integer := 0;
  v_rep_delta integer := 0;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_group from public.beta_groups where id = p_group_id for update;
  if not found then
    raise exception 'Group not found';
  end if;
  if v_group.status = 'completed' then
    raise exception 'Completed group cannot be left';
  end if;

  select * into v_member
  from public.group_members
  where group_id = p_group_id and user_id = v_uid and status = 'joined'
  for update;
  if not found then
    raise exception 'Active group membership not found';
  end if;

  perform 1 from public.users where id = v_uid for update;

  update public.group_members
    set status = 'left'
    where id = v_member.id;

  if v_group.status in ('open', 'setup') then
    v_refund_returned := v_member.refund_amount;
    v_rep_delta := -10;

    update public.users
      set available_points = available_points + v_refund_returned,
          locked_points = greatest(0, locked_points - v_member.refund_amount),
          reputation = greatest(0, reputation + v_rep_delta)
      where id = v_uid;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_uid, null, v_refund_returned, -v_member.refund_amount, 'group_left_before_start');
  else
    -- active aşamada erken çıkış: tüm giriş puanı yanar, -25 GP
    v_refund_returned := 0;
    v_rep_delta := -25;

    update public.users
      set locked_points = greatest(0, locked_points - v_member.refund_amount),
          reputation = greatest(0, reputation + v_rep_delta)
      where id = v_uid;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_uid, null, 0, -v_member.refund_amount, 'group_left_active_forfeited');
  end if;

  return jsonb_build_object(
    'refund_returned', v_refund_returned,
    'reputation_delta', v_rep_delta
  );
end;
$$;

-- 4c) Kurulum aşaması elemesi + yedek terfisi (yalnızca cron / service_role)
create or replace function public.evict_setup_timeouts()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := (now() at time zone 'utc');
  v_evicted integer := 0;
  v_promoted integer := 0;
  v_started integer := 0;
  v_group record;
  v_member record;
  v_backup_id uuid;
begin
  for v_group in
    select * from public.beta_groups
    where status = 'setup'
      and setup_deadline_at is not null
      and setup_deadline_at <= v_now
    for update
  loop
    for v_member in
      select * from public.group_members
      where group_id = v_group.id
        and status = 'joined'
        and role = 'active'
        and setup_verified_at is null
      for update
    loop
      update public.group_members set status = 'evicted' where id = v_member.id;

      update public.users
        set available_points = available_points + v_member.refund_amount,
            locked_points = greatest(0, locked_points - v_member.refund_amount),
            reputation = greatest(0, reputation - 10)
        where id = v_member.user_id;

      insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
      values (v_member.user_id, null, v_member.refund_amount, -v_member.refund_amount, 'group_setup_timeout_evicted');

      v_evicted := v_evicted + 1;

      -- Sıradaki yedek üyeyi active koltuğuna terfi ettir
      select id into v_backup_id
      from public.group_members
      where group_id = v_group.id
        and status = 'joined'
        and role = 'backup'
      order by created_at asc
      limit 1
      for update;

      if v_backup_id is not null then
        update public.group_members set role = 'active' where id = v_backup_id;
        v_promoted := v_promoted + 1;
      end if;
    end loop;

    update public.beta_groups
      set status = 'active',
          started_at = v_now
      where id = v_group.id;
    v_started := v_started + 1;
  end loop;

  return jsonb_build_object(
    'ran_at_utc', v_now,
    'evicted', v_evicted,
    'promoted', v_promoted,
    'groups_started', v_started
  );
end;
$$;

revoke execute on function public.evict_setup_timeouts() from public, anon, authenticated;

-- 4d) Günlük %70 tamamlama ve 3 ihtar değerlendirmesi (yalnızca cron / service_role)
create or replace function public.evaluate_group_day(p_day_utc date default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := (now() at time zone 'utc');
  v_day date := coalesce(p_day_utc, ((v_now at time zone 'utc')::date - 1));
  v_strikes_added integer := 0;
  v_kicked integer := 0;
  v_group record;
  v_member record;
  v_peer_count integer;
  v_done_count integer;
  v_new_strikes integer;
begin
  for v_group in
    select * from public.beta_groups
    where status = 'active'
    for update
  loop
    select count(*) into v_peer_count
    from public.group_members
    where group_id = v_group.id and status = 'joined';

    if v_peer_count <= 1 then
      continue;
    end if;

    for v_member in
      select * from public.group_members
      where group_id = v_group.id and status = 'joined'
      for update
    loop
      select count(*) into v_done_count
      from public.group_daily_checks
      where group_id = v_group.id
        and member_id = v_member.id
        and target_app_id <> v_member.app_id
        and check_day_utc = v_day;

      if (v_done_count::numeric / greatest(v_peer_count - 1, 1)::numeric) < 0.70 then
        v_new_strikes := v_member.strikes + 1;
        v_strikes_added := v_strikes_added + 1;

        if v_new_strikes >= 3 then
          update public.group_members
            set strikes = v_new_strikes,
                status = 'evicted'
            where id = v_member.id;

          update public.users
            set locked_points = greatest(0, locked_points - v_member.refund_amount),
                reputation = greatest(0, reputation - 25)
            where id = v_member.user_id;

          insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
          values (v_member.user_id, null, 0, -v_member.refund_amount, 'group_evicted_3_strikes');

          v_kicked := v_kicked + 1;
        else
          update public.group_members
            set strikes = v_new_strikes
            where id = v_member.id;
        end if;
      end if;
    end loop;
  end loop;

  return jsonb_build_object(
    'evaluated_day_utc', v_day,
    'strikes_added', v_strikes_added,
    'evicted', v_kicked
  );
end;
$$;

revoke execute on function public.evaluate_group_day(date) from public, anon, authenticated;

-- 4e) 14 günlük grup tamamlama (ekstra puan yok: yalnızca refund_amount iade + 15 GP; cron/service_role)
create or replace function public.complete_beta_group(p_group_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_now timestamptz := (now() at time zone 'utc');
  v_group public.beta_groups%rowtype;
  v_member record;
  v_completed_members integer := 0;
begin
  select * into v_group from public.beta_groups where id = p_group_id for update;
  if not found then
    raise exception 'Group not found';
  end if;
  if v_group.status <> 'active' then
    raise exception 'Only active groups can be completed';
  end if;
  if v_group.started_at is not null and v_now < v_group.started_at + interval '14 days' then
    raise exception '14-day testing period has not elapsed yet';
  end if;

  for v_member in
    select * from public.group_members
    where group_id = p_group_id and status = 'joined'
    for update
  loop
    update public.group_members
      set status = 'completed'
      where id = v_member.id;

    update public.users
      set available_points = available_points + v_member.refund_amount,
          locked_points = greatest(0, locked_points - v_member.refund_amount),
          reputation = reputation + 15
      where id = v_member.user_id;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (v_member.user_id, null, v_member.refund_amount, -v_member.refund_amount, 'group_completed_refund');

    v_completed_members := v_completed_members + 1;
  end loop;

  update public.beta_groups
    set status = 'completed',
        completed_at = v_now
    where id = p_group_id;

  return jsonb_build_object(
    'completed_at_utc', v_now,
    'completed_members', v_completed_members
  );
end;
$$;

revoke execute on function public.complete_beta_group(uuid) from public, anon, authenticated;

-- 4f) Grup içi erişilemiyor bildirimi (5 benzersiz üye -> çıkarılma, yarım iade, -10 GP)
create or replace function public.report_group_app_inaccessible(
  p_group_id uuid,
  p_target_app_id uuid,
  p_details text default ''
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_target_key text := p_group_id::text || ':' || p_target_app_id::text;
  v_target_member public.group_members%rowtype;
  v_report_count integer;
  v_half_refund integer := 0;
  v_removed boolean := false;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  -- Bildiren kişi grubun aktif bir üyesi olmalı
  if not exists (
    select 1 from public.group_members
    where group_id = p_group_id and user_id = v_uid and status = 'joined'
  ) then
    raise exception 'Only active group members can report inaccessible apps';
  end if;

  select * into v_target_member
  from public.group_members
  where group_id = p_group_id and app_id = p_target_app_id and status = 'joined'
  for update;

  if not found then
    raise exception 'Target app is not active in this group';
  end if;
  if v_target_member.user_id = v_uid then
    raise exception 'Cannot report your own app as inaccessible';
  end if;

  insert into public.content_reports (
    reporter_id, target_type, target_id, reason, details, status
  ) values (
    v_uid, 'listing', v_target_key, 'inaccessible',
    left(trim(coalesce(p_details, '')), 500), 'open'
  )
  on conflict (reporter_id, target_type, target_id) do nothing;

  select count(distinct reporter_id) into v_report_count
  from public.content_reports
  where target_type = 'listing'
    and target_id = v_target_key
    and reason = 'inaccessible';

  if v_report_count >= 5 then
    v_half_refund := v_target_member.refund_amount / 2;

    update public.group_members
      set status = 'evicted'
      where id = v_target_member.id;

    update public.users
      set available_points = available_points + v_half_refund,
          locked_points = greatest(0, locked_points - v_target_member.refund_amount),
          reputation = greatest(0, reputation - 10)
      where id = v_target_member.user_id;

    insert into public.points_ledger (user_id, session_id, delta_available, delta_locked, reason)
    values (
      v_target_member.user_id, null,
      v_half_refund, -v_target_member.refund_amount,
      'group_app_inaccessible_removed'
    );

    v_removed := true;
  end if;

  return jsonb_build_object(
    'report_count', v_report_count,
    'threshold', 5,
    'removed_from_group', v_removed,
    'refund_returned', v_half_refund,
    'reputation_delta', case when v_removed then -10 else 0 end
  );
end;
$$;

-- =============================================================================
-- 5) SUNUCU TARAFI dHash TEKİLLİĞİ VE GELİŞTİRİCİ ONAY KİLİDİ
-- =============================================================================

create table if not exists public.submitted_dhashes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  session_id uuid references public.test_sessions (id) on delete set null,
  dhash text not null check (dhash ~ '^[0-9a-fA-F]{16}$'),
  created_at timestamptz not null default (now() at time zone 'utc')
);

create index if not exists idx_submitted_dhashes_listing_hash
  on public.submitted_dhashes (listing_id, lower(dhash));
create index if not exists idx_submitted_dhashes_user_hash
  on public.submitted_dhashes (user_id, lower(dhash));

alter table public.submitted_dhashes enable row level security;

drop policy if exists submitted_dhashes_select_self on public.submitted_dhashes;
create policy submitted_dhashes_select_self on public.submitted_dhashes
  for select to authenticated
  using (user_id = auth.uid());

revoke insert, update, delete on public.submitted_dhashes from anon, authenticated;

-- 64-bit hex dHash Hamming mesafesi (0..64)
create or replace function public.dhash_hamming_distance(p_a text, p_b text)
returns integer
language plpgsql
immutable
as $$
declare
  v_a bit(64);
  v_b bit(64);
  v_xor bit(64);
  v_dist integer := 0;
  v_i integer;
begin
  if p_a is null or p_b is null
     or p_a !~ '^[0-9a-fA-F]{16}$'
     or p_b !~ '^[0-9a-fA-F]{16}$' then
    return 64;
  end if;
  v_a := ('x' || lower(p_a))::bit(64);
  v_b := ('x' || lower(p_b))::bit(64);
  v_xor := v_a # v_b;
  for v_i in 0..63 loop
    if get_bit(v_xor, v_i) = 1 then
      v_dist := v_dist + 1;
    end if;
  end loop;
  return v_dist;
end;
$$;

-- submit_checkpoint güncellemesi: sunucu now() ile exact + <=5 Hamming dHash tekrarını reddeder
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
  v_clean_hash text := lower(trim(coalesce(p_dhash, '')));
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
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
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

  -- Sunucu tarafı dHash tekillik kontrolü (exact veya Hamming <= 5 reddedilir)
  if v_clean_hash ~ '^[0-9a-f]{16}$' then
    if exists (
      select 1 from public.submitted_dhashes sd
      where (sd.listing_id = v_session.listing_id or sd.user_id = v_uid)
        and (
          lower(sd.dhash) = v_clean_hash
          or public.dhash_hamming_distance(sd.dhash, v_clean_hash) <= 5
        )
    ) then
      raise exception 'Duplicate or near-duplicate screenshot hash detected';
    end if;
  end if;

  -- UTC sunucu saati pencere ve 1 kez 12 saatlik telafi kontrolü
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
    p_session_id, p_day, nullif(v_clean_hash, ''), p_ocr_status, p_decision, p_reason_code,
    trim(p_feedback_text), p_crash_reported, v_now + interval '48 hours',
    case when p_day in (1, 14) then v_now else null end,
    case when p_day in (1, 14) then null else v_now + interval '48 hours' end
  )
  returning id into v_checkpoint_id;

  if v_clean_hash ~ '^[0-9a-f]{16}$' then
    insert into public.submitted_dhashes (user_id, listing_id, session_id, dhash, created_at)
    values (v_uid, v_session.listing_id, p_session_id, v_clean_hash, v_now);
  end if;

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
          trust_score = least(100, trust_score + 10)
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

-- Geliştirici tek tıkla testçinin puanını yakamaz: review_checkpoint istemciye kapatılır.
revoke execute on function public.review_checkpoint(uuid, boolean)
  from public, anon, authenticated;

-- =============================================================================
-- 7) GERÇEK UYGULAMA İKONU ALANI (Parça 12C — İdempotent, RLS/RPC Uyumlu)
-- =============================================================================

alter table public.listings
  add column if not exists icon_url text;

alter table public.discover_apps
  add column if not exists icon_url text;
