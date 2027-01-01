-- =============================================================================
-- Bible Study & Memorisation App — v3.0.0 Migration
-- Migration: 002_v3_vouchers_families_leaderboards.sql
--
-- Adds:
--   1. public.member_family enum ('faith', 'love', 'hope', 'peace', 'humility')
--   2. public.member_role enum ('brother', 'sister')
--   3. Profile extensions: voucher_code, primary_study_id, family, member_role
--   4. public.vouchers table + RLS + SECURITY DEFINER RPC public.claim_voucher(p_code)
--   5. Scoped public leaderboard views (General, Per Study, Per Family, Brother/Sister)
--      without exposing user_id or voucher_code.
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 1. Member Family & Member Role Enums
-- -----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1
    from pg_type t
    join pg_namespace n on n.oid = t.typnamespace
    where t.typname = 'member_family'
      and n.nspname = 'public'
  ) then
    create type public.member_family as enum (
      'faith',
      'love',
      'hope',
      'peace',
      'humility'
    );
  end if;

  if not exists (
    select 1
    from pg_type t
    join pg_namespace n on n.oid = t.typnamespace
    where t.typname = 'member_role'
      and n.nspname = 'public'
  ) then
    create type public.member_role as enum (
      'brother',
      'sister'
    );
  end if;
end
$$;

-- -----------------------------------------------------------------------------
-- 2. Extend public.profiles with Voucher, Primary Study, Family & Role
-- -----------------------------------------------------------------------------
alter table public.profiles
  add column if not exists voucher_code text unique,
  add column if not exists primary_study_id text,
  add column if not exists family public.member_family,
  add column if not exists member_role public.member_role;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_voucher_code_format'
  ) then
    alter table public.profiles
      add constraint profiles_voucher_code_format
      check (voucher_code is null or voucher_code ~ '^CYB[0-9]{6}$');
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'profiles_primary_study_id_length'
  ) then
    alter table public.profiles
      add constraint profiles_primary_study_id_length
      check (primary_study_id is null or char_length(btrim(primary_study_id)) between 1 and 100);
  end if;
end
$$;

-- -----------------------------------------------------------------------------
-- 3. Vouchers Table, RLS & SECURITY DEFINER RPC: claim_voucher
-- -----------------------------------------------------------------------------
create table if not exists public.vouchers (
  code text primary key,
  is_active boolean not null default true,
  claimed_by uuid references auth.users(id) on delete set null,
  claimed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint vouchers_code_format check (code ~ '^CYB[0-9]{6}$')
);

comment on table public.vouchers is
  'CYB registration voucher codes. Claimed exclusively via SECURITY DEFINER RPC public.claim_voucher(p_code).';

create index if not exists idx_vouchers_claimed_by
  on public.vouchers (claimed_by)
  where claimed_by is not null;

alter table public.vouchers enable row level security;

-- Authenticated users can only inspect a voucher they have already claimed themselves.
-- Unclaimed vouchers and other users' claims are never directly readable.
drop policy if exists "vouchers_select_own" on public.vouchers;
create policy "vouchers_select_own"
  on public.vouchers for select
  to authenticated
  using (claimed_by = auth.uid());

revoke all on public.vouchers from anon, authenticated;
grant select on public.vouchers to authenticated;

-- Helper: deterministic offline-compatible CYB checksum validation
-- Format: CYB + 5 digits + 1 check digit where ((d1+d2+d3+d4+d5) * 7 + 3) % 10 == d6
create or replace function public.is_valid_cyb_voucher_code(p_code text)
returns boolean
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_norm text;
  v_digits text;
  v_sum integer;
  v_expected integer;
begin
  if p_code is null then
    return false;
  end if;

  v_norm := regexp_replace(upper(p_code), '[\s-]+', '', 'g');
  if v_norm !~ '^CYB[0-9]{6}$' then
    return false;
  end if;

  v_digits := substr(v_norm, 4, 6);
  v_sum :=
    substr(v_digits, 1, 1)::integer +
    substr(v_digits, 2, 1)::integer +
    substr(v_digits, 3, 1)::integer +
    substr(v_digits, 4, 1)::integer +
    substr(v_digits, 5, 1)::integer;

  v_expected := ((v_sum * 7) + 3) % 10;
  return v_expected = substr(v_digits, 6, 1)::integer;
end;
$$;

create or replace function public.claim_voucher(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_norm text;
  v_voucher record;
  v_now timestamptz := now();
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;

  v_norm := regexp_replace(upper(coalesce(p_code, '')), '[\s-]+', '', 'g');

  if not public.is_valid_cyb_voucher_code(v_norm) then
    raise exception 'Invalid CYB voucher code format or checksum' using errcode = '22023';
  end if;

  -- Lock existing voucher row if pre-seeded
  select code, is_active, claimed_by, claimed_at
    into v_voucher
    from public.vouchers
   where code = v_norm
     for update;

  if not found then
    -- Support offline-issued valid CYB codes by registering & claiming atomically
    insert into public.vouchers (code, is_active, claimed_by, claimed_at)
    values (v_norm, true, v_user_id, v_now)
    on conflict (code) do nothing;

    select code, is_active, claimed_by, claimed_at
      into v_voucher
      from public.vouchers
     where code = v_norm
       for update;
  end if;

  if not v_voucher.is_active then
    raise exception 'Voucher code is inactive' using errcode = 'P0001';
  end if;

  if v_voucher.claimed_by is not null and v_voucher.claimed_by <> v_user_id then
    raise exception 'Voucher code has already been claimed' using errcode = 'P0001';
  end if;

  if v_voucher.claimed_by is null then
    update public.vouchers
       set claimed_by = v_user_id,
           claimed_at = v_now
     where code = v_norm;
  else
    v_now := coalesce(v_voucher.claimed_at, v_now);
  end if;

  -- Bind voucher_code to caller's profile if profile already exists
  update public.profiles
     set voucher_code = v_norm,
         updated_at = now()
   where id = v_user_id
     and (voucher_code is null or voucher_code = v_norm);

  return jsonb_build_object(
    'status', case when v_voucher.claimed_by = v_user_id then 'already_claimed_by_user' else 'claimed' end,
    'code', v_norm,
    'claimed_at', v_now
  );
end;
$$;

revoke all on function public.claim_voucher(text) from public;
grant execute on function public.claim_voucher(text) to authenticated;

-- -----------------------------------------------------------------------------
-- 4. Propagate Family & Role to leaderboard_entries + Scoped Leaderboard Views
-- -----------------------------------------------------------------------------
alter table public.leaderboard_entries
  add column if not exists family public.member_family,
  add column if not exists member_role public.member_role;

create index if not exists idx_leaderboard_family
  on public.leaderboard_entries (family, best_score desc)
  where family is not null;

create index if not exists idx_leaderboard_role
  on public.leaderboard_entries (member_role, best_score desc)
  where member_role is not null;

-- Backfill existing leaderboard_entries from profiles
update public.leaderboard_entries le
   set family = p.family,
       member_role = p.member_role
  from public.profiles p
 where p.id = le.user_id
   and (le.family is distinct from p.family or le.member_role is distinct from p.member_role);

-- Keep display_name, family, and member_role in sync when profile updates
create or replace function public.sync_profile_display_name_to_leaderboard()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.display_name is distinct from old.display_name
     or new.family is distinct from old.family
     or new.member_role is distinct from old.member_role then
    update public.leaderboard_entries
       set display_name = btrim(new.display_name),
           family = new.family,
           member_role = new.member_role,
           updated_at = now()
     where user_id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_sync_leaderboard_name on public.profiles;
create trigger trg_profiles_sync_leaderboard_name
  after update of display_name, family, member_role on public.profiles
  for each row
  execute function public.sync_profile_display_name_to_leaderboard();

-- Populate family & member_role automatically on new leaderboard_entries inserts
create or replace function public.populate_leaderboard_member_metadata()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_profile record;
begin
  select family, member_role
    into v_profile
    from public.profiles
   where id = new.user_id;

  if found then
    new.family := coalesce(new.family, v_profile.family);
    new.member_role := coalesce(new.member_role, v_profile.member_role);
  end if;
  return new;
end;
$$;

drop trigger if exists trg_leaderboard_populate_member_metadata on public.leaderboard_entries;
create trigger trg_leaderboard_populate_member_metadata
  before insert or update on public.leaderboard_entries
  for each row
  execute function public.populate_leaderboard_member_metadata();

-- 4a. Per-Study Leaderboard View (updated with family & member_role; NO user_id or voucher_code)
create or replace view public.leaderboard_view
with (security_invoker = true) as
select
  le.study_id,
  coalesce(s.title, le.study_id) as study_title,
  le.quiz_category,
  le.display_name,
  le.family,
  le.member_role,
  le.best_score as score,
  le.max_score,
  le.best_accuracy_pct as accuracy_pct,
  le.best_duration_seconds as duration_seconds,
  le.achieved_at,
  dense_rank() over (
    partition by le.study_id, le.quiz_category
    order by
      le.best_score desc,
      le.best_accuracy_pct desc,
      le.best_duration_seconds asc nulls last,
      le.achieved_at asc
  ) as rank
from public.leaderboard_entries le
left join public.studies s on s.study_id = le.study_id;

comment on view public.leaderboard_view is
  'Public per-study & per-category ranked leaderboard view. Exposes only public ranking fields (no user_id or voucher_code).';

-- 4b. General (Overall) Leaderboard View
create or replace view public.leaderboard_general_view
with (security_invoker = true) as
with agg as (
  select
    le.user_id,
    max(le.display_name) as display_name,
    max(le.family::text)::public.member_family as family,
    max(le.member_role::text)::public.member_role as member_role,
    sum(le.best_score)::integer as total_score,
    sum(le.max_score)::integer as total_max_score,
    round((sum(le.best_score)::numeric / nullif(sum(le.max_score)::numeric, 0)) * 100.0, 2) as accuracy_pct,
    count(distinct le.study_id)::integer as studies_completed,
    max(le.achieved_at) as last_achieved_at
  from public.leaderboard_entries le
  group by le.user_id
)
select
  display_name,
  family,
  member_role,
  total_score,
  total_max_score,
  accuracy_pct,
  studies_completed,
  last_achieved_at,
  dense_rank() over (
    order by
      total_score desc,
      accuracy_pct desc,
      studies_completed desc,
      last_achieved_at asc
  ) as rank
from agg;

comment on view public.leaderboard_general_view is
  'Public overall (General) leaderboard view ranked across all studies. Exposes no user_id or voucher_code.';

-- 4c. Per-Family Leaderboard View (Faith, Love, Hope, Peace, Humility)
create or replace view public.leaderboard_family_view
with (security_invoker = true) as
with agg as (
  select
    le.user_id,
    max(le.display_name) as display_name,
    max(le.family::text)::public.member_family as family,
    max(le.member_role::text)::public.member_role as member_role,
    sum(le.best_score)::integer as total_score,
    sum(le.max_score)::integer as total_max_score,
    round((sum(le.best_score)::numeric / nullif(sum(le.max_score)::numeric, 0)) * 100.0, 2) as accuracy_pct,
    count(distinct le.study_id)::integer as studies_completed,
    max(le.achieved_at) as last_achieved_at
  from public.leaderboard_entries le
  where le.family is not null
  group by le.user_id
)
select
  family,
  display_name,
  member_role,
  total_score,
  total_max_score,
  accuracy_pct,
  studies_completed,
  last_achieved_at,
  dense_rank() over (
    partition by family
    order by
      total_score desc,
      accuracy_pct desc,
      studies_completed desc,
      last_achieved_at asc
  ) as rank
from agg;

comment on view public.leaderboard_family_view is
  'Public per-family (Faith, Love, Hope, Peace, Humility) leaderboard view. Exposes no user_id or voucher_code.';

-- 4d. Brother / Sister Leaderboard View
create or replace view public.leaderboard_role_view
with (security_invoker = true) as
with agg as (
  select
    le.user_id,
    max(le.display_name) as display_name,
    max(le.family::text)::public.member_family as family,
    max(le.member_role::text)::public.member_role as member_role,
    sum(le.best_score)::integer as total_score,
    sum(le.max_score)::integer as total_max_score,
    round((sum(le.best_score)::numeric / nullif(sum(le.max_score)::numeric, 0)) * 100.0, 2) as accuracy_pct,
    count(distinct le.study_id)::integer as studies_completed,
    max(le.achieved_at) as last_achieved_at
  from public.leaderboard_entries le
  where le.member_role is not null
  group by le.user_id
)
select
  member_role,
  display_name,
  family,
  total_score,
  total_max_score,
  accuracy_pct,
  studies_completed,
  last_achieved_at,
  dense_rank() over (
    partition by member_role
    order by
      total_score desc,
      accuracy_pct desc,
      studies_completed desc,
      last_achieved_at asc
  ) as rank
from agg;

comment on view public.leaderboard_role_view is
  'Public Brother / Sister leaderboard view. Exposes no user_id or voucher_code.';

grant select on public.leaderboard_view to anon, authenticated;
grant select on public.leaderboard_general_view to anon, authenticated;
grant select on public.leaderboard_family_view to anon, authenticated;
grant select on public.leaderboard_role_view to anon, authenticated;

commit;
