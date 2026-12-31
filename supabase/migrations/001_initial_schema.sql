-- =============================================================================
-- Bible Study & Memorisation App — Initial Supabase Schema
-- Migration: 001_initial_schema.sql
--
-- Architecture:
--   - Offline-first: local app bundle (assets/data/studies_and_quizzes.json)
--     is the primary source of truth for study content and quizzes.
--   - Identity: Supabase Anonymous Auth (auth.uid()) mapped 1:1 to public.profiles.
--     Display name alone is NEVER used for authentication.
--   - Privacy: Row Level Security (RLS) is enabled on all tables. Private quiz
--     attempts and sync checkpoints are visible only to their owner.
--   - Leaderboard: Public read-only table + ranked view exposing only public
--     ranking fields (display_name, score, study, quiz_category, rank).
--     Writes happen exclusively through the validated RPC `submit_quiz_attempt`.
--   - Idempotency: Enforced via UNIQUE (user_id, client_attempt_id).
-- =============================================================================

begin;

-- Required extension for gen_random_uuid()
create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. Custom Types
-- -----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1
    from pg_type t
    join pg_namespace n on n.oid = t.typnamespace
    where t.typname = 'quiz_category'
      and n.nspname = 'public'
  ) then
    create type public.quiz_category as enum ('mcq', 'structural', 'daily');
  end if;
end
$$;

-- -----------------------------------------------------------------------------
-- 2. Shared Utility Trigger Function
-- -----------------------------------------------------------------------------
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 3. User Profiles & Anonymous-Auth Identity Mapping
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  is_anonymous boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_display_name_length
    check (char_length(btrim(display_name)) between 2 and 40)
);

comment on table public.profiles is
  'Maps Supabase auth.uid() (including anonymous auth sessions) to a user display name. Display name alone is never authentication.';

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row
  execute function public.handle_updated_at();

-- -----------------------------------------------------------------------------
-- 4. Reference Metadata Tables (Local App Remains Primary Source of Truth)
-- -----------------------------------------------------------------------------
create table if not exists public.studies (
  study_id text primary key,
  study_number integer not null unique check (study_number > 0),
  title text not null,
  bible_references text[] not null default '{}',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint studies_study_id_length
    check (char_length(btrim(study_id)) between 1 and 100)
);

comment on table public.studies is
  'Optional reference metadata for Bible studies. The local app bundle remains the primary source of truth.';

drop trigger if exists trg_studies_updated_at on public.studies;
create trigger trg_studies_updated_at
  before update on public.studies
  for each row
  execute function public.handle_updated_at();

create table if not exists public.quizzes (
  quiz_id text primary key,
  study_id text not null references public.studies(study_id) on delete cascade,
  category public.quiz_category not null,
  title text not null,
  max_score integer not null check (max_score between 1 and 1000),
  question_count integer not null check (question_count between 1 and 200),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint quizzes_quiz_id_length
    check (char_length(btrim(quiz_id)) between 1 and 120)
);

comment on table public.quizzes is
  'Optional reference metadata for quiz packs per study and category.';

create index if not exists idx_quizzes_study_category
  on public.quizzes (study_id, category);

drop trigger if exists trg_quizzes_updated_at on public.quizzes;
create trigger trg_quizzes_updated_at
  before update on public.quizzes
  for each row
  execute function public.handle_updated_at();

-- -----------------------------------------------------------------------------
-- 5. Quiz Attempts (Private Per-User, Idempotent via client_attempt_id)
-- -----------------------------------------------------------------------------
create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  client_attempt_id uuid not null,
  user_id uuid not null references public.profiles(id) on delete cascade,
  study_id text not null,
  quiz_id text references public.quizzes(quiz_id) on delete set null,
  quiz_category public.quiz_category not null,
  score integer not null check (score >= 0),
  max_score integer not null check (max_score between 1 and 1000),
  accuracy_pct numeric(5, 2) generated always as (
    round((score::numeric / max_score::numeric) * 100.0, 2)
  ) stored,
  duration_seconds integer
    check (duration_seconds is null or (duration_seconds between 0 and 86400)),
  completed_at timestamptz not null,
  synced_at timestamptz not null default now(),
  constraint quiz_attempts_study_id_length
    check (char_length(btrim(study_id)) between 1 and 100),
  constraint quiz_attempts_score_lte_max
    check (score <= max_score),
  constraint quiz_attempts_user_client_attempt_unique
    unique (user_id, client_attempt_id)
);

comment on table public.quiz_attempts is
  'Private per-user quiz attempt history. Idempotency is guaranteed by UNIQUE (user_id, client_attempt_id).';

create index if not exists idx_quiz_attempts_user_completed
  on public.quiz_attempts (user_id, completed_at desc);

create index if not exists idx_quiz_attempts_user_synced
  on public.quiz_attempts (user_id, synced_at desc);

create index if not exists idx_quiz_attempts_study_category_score
  on public.quiz_attempts (study_id, quiz_category, score desc, duration_seconds asc nulls last, completed_at asc);

-- -----------------------------------------------------------------------------
-- 6. Leaderboard Records & Public Ranked View
-- -----------------------------------------------------------------------------
create table if not exists public.leaderboard_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  display_name text not null,
  study_id text not null,
  quiz_category public.quiz_category not null,
  best_score integer not null check (best_score >= 0),
  max_score integer not null check (max_score between 1 and 1000),
  best_accuracy_pct numeric(5, 2) generated always as (
    round((best_score::numeric / max_score::numeric) * 100.0, 2)
  ) stored,
  best_duration_seconds integer
    check (best_duration_seconds is null or (best_duration_seconds between 0 and 86400)),
  achieved_at timestamptz not null,
  updated_at timestamptz not null default now(),
  constraint leaderboard_entries_score_lte_max
    check (best_score <= max_score),
  constraint leaderboard_entries_user_study_category_unique
    unique (user_id, study_id, quiz_category)
);

comment on table public.leaderboard_entries is
  'Best score per (user, study, quiz_category). Maintained exclusively by submit_quiz_attempt() RPC; clients have read-only access.';

create index if not exists idx_leaderboard_ranking
  on public.leaderboard_entries (
    study_id,
    quiz_category,
    best_score desc,
    best_accuracy_pct desc,
    best_duration_seconds asc nulls last,
    achieved_at asc
  );

drop trigger if exists trg_leaderboard_entries_updated_at on public.leaderboard_entries;
create trigger trg_leaderboard_entries_updated_at
  before update on public.leaderboard_entries
  for each row
  execute function public.handle_updated_at();

-- Keep display_name in leaderboard_entries synchronized when a user renames their profile
create or replace function public.sync_profile_display_name_to_leaderboard()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.display_name is distinct from old.display_name then
    update public.leaderboard_entries
       set display_name = btrim(new.display_name),
           updated_at = now()
     where user_id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_sync_leaderboard_name on public.profiles;
create trigger trg_profiles_sync_leaderboard_name
  after update of display_name on public.profiles
  for each row
  execute function public.sync_profile_display_name_to_leaderboard();

-- Public ranked leaderboard view (exposes ONLY public ranking fields, no user_id)
create or replace view public.leaderboard_view
with (security_invoker = true) as
select
  le.study_id,
  coalesce(s.title, le.study_id) as study_title,
  le.quiz_category,
  le.display_name,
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
  'Public ranked leaderboard view exposing only display_name, score, study, quiz_category, and rank.';

-- -----------------------------------------------------------------------------
-- 7. Synchronisation Tracking
-- -----------------------------------------------------------------------------
create table if not exists public.sync_checkpoints (
  user_id uuid not null references public.profiles(id) on delete cascade,
  device_id text not null,
  last_synced_at timestamptz not null default now(),
  last_client_attempt_id uuid,
  synced_attempt_count integer not null default 0 check (synced_attempt_count >= 0),
  app_version text,
  updated_at timestamptz not null default now(),
  primary key (user_id, device_id),
  constraint sync_checkpoints_device_id_length
    check (char_length(btrim(device_id)) between 1 and 128)
);

comment on table public.sync_checkpoints is
  'Per-user, per-device offline sync cursor and attempt counters.';

drop trigger if exists trg_sync_checkpoints_updated_at on public.sync_checkpoints;
create trigger trg_sync_checkpoints_updated_at
  before update on public.sync_checkpoints
  for each row
  execute function public.handle_updated_at();

-- -----------------------------------------------------------------------------
-- 8. Row Level Security (RLS) & Table Privileges
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.studies enable row level security;
alter table public.quizzes enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.leaderboard_entries enable row level security;
alter table public.sync_checkpoints enable row level security;

-- Profiles: users can only read/create/update their own profile
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (id = auth.uid());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Studies & Quizzes: public read-only reference metadata
drop policy if exists "studies_select_public" on public.studies;
create policy "studies_select_public"
  on public.studies for select
  to anon, authenticated
  using (is_active = true);

drop policy if exists "quizzes_select_public" on public.quizzes;
create policy "quizzes_select_public"
  on public.quizzes for select
  to anon, authenticated
  using (is_active = true);

-- Quiz Attempts: strictly private to owner; writes go through submit_quiz_attempt() RPC
drop policy if exists "quiz_attempts_select_own" on public.quiz_attempts;
create policy "quiz_attempts_select_own"
  on public.quiz_attempts for select
  to authenticated
  using (user_id = auth.uid());

-- Leaderboard Entries: public read-only; writes exclusively via submit_quiz_attempt() RPC
drop policy if exists "leaderboard_entries_select_public" on public.leaderboard_entries;
create policy "leaderboard_entries_select_public"
  on public.leaderboard_entries for select
  to anon, authenticated
  using (true);

-- Sync Checkpoints: strictly private to owner
drop policy if exists "sync_checkpoints_select_own" on public.sync_checkpoints;
create policy "sync_checkpoints_select_own"
  on public.sync_checkpoints for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "sync_checkpoints_insert_own" on public.sync_checkpoints;
create policy "sync_checkpoints_insert_own"
  on public.sync_checkpoints for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "sync_checkpoints_update_own" on public.sync_checkpoints;
create policy "sync_checkpoints_update_own"
  on public.sync_checkpoints for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Principle of least privilege: revoke direct client mutations on protected tables
revoke insert, update, delete on public.studies from anon, authenticated;
revoke insert, update, delete on public.quizzes from anon, authenticated;
revoke insert, update, delete on public.quiz_attempts from anon, authenticated;
revoke insert, update, delete on public.leaderboard_entries from anon, authenticated;

grant select on public.studies to anon, authenticated;
grant select on public.quizzes to anon, authenticated;
grant select on public.leaderboard_entries to anon, authenticated;
grant select on public.leaderboard_view to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select on public.quiz_attempts to authenticated;
grant select, insert, update on public.sync_checkpoints to authenticated;

-- -----------------------------------------------------------------------------
-- 9. Validated, Idempotent, Rate-Limited RPC: submit_quiz_attempt
-- -----------------------------------------------------------------------------
create or replace function public.submit_quiz_attempt(
  p_client_attempt_id uuid,
  p_study_id text,
  p_quiz_category public.quiz_category,
  p_score integer,
  p_max_score integer,
  p_completed_at timestamptz,
  p_quiz_id text default null,
  p_duration_seconds integer default null,
  p_display_name text default null,
  p_device_id text default null,
  p_app_version text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_existing record;
  v_recent_count integer;
  v_quiz record;
  v_display_name text;
  v_attempt_id uuid;
  v_synced_at timestamptz := now();
  v_leaderboard_updated boolean := false;
  v_clean_study_id text := btrim(coalesce(p_study_id, ''));
  v_clean_display_name text := nullif(btrim(coalesce(p_display_name, '')), '');
  v_clean_device_id text := nullif(btrim(coalesce(p_device_id, '')), '');
begin
  -- 1. Authentication check (Supabase Anonymous Auth or full Auth)
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;

  -- 2. Input & bounds validation
  if p_client_attempt_id is null then
    raise exception 'client_attempt_id is required' using errcode = '22023';
  end if;

  if char_length(v_clean_study_id) < 1 or char_length(v_clean_study_id) > 100 then
    raise exception 'study_id must be between 1 and 100 characters' using errcode = '22023';
  end if;

  if p_max_score is null or p_max_score < 1 or p_max_score > 1000 then
    raise exception 'max_score must be between 1 and 1000' using errcode = '22023';
  end if;

  if p_score is null or p_score < 0 or p_score > p_max_score then
    raise exception 'score must be between 0 and max_score' using errcode = '22023';
  end if;

  if p_duration_seconds is not null and (p_duration_seconds < 0 or p_duration_seconds > 86400) then
    raise exception 'duration_seconds must be between 0 and 86400' using errcode = '22023';
  end if;

  if p_completed_at is null
     or p_completed_at > now() + interval '10 minutes'
     or p_completed_at < timestamptz '2025-01-01 00:00:00+00' then
    raise exception 'completed_at is out of valid range' using errcode = '22023';
  end if;

  -- Cross-check against reference quiz metadata if quiz_id is provided and seeded
  if p_quiz_id is not null then
    select quiz_id, study_id, category, max_score
      into v_quiz
      from public.quizzes
     where quiz_id = p_quiz_id;

    if found then
      if v_quiz.category <> p_quiz_category then
        raise exception 'quiz_category does not match quiz metadata' using errcode = '22023';
      end if;
      if p_max_score > v_quiz.max_score then
        raise exception 'max_score exceeds authoritative quiz max_score' using errcode = '22023';
      end if;
    end if;
  end if;

  -- 3. Idempotency check BEFORE rate limiting (safe for offline retries)
  select id, synced_at
    into v_existing
    from public.quiz_attempts
   where user_id = v_user_id
     and client_attempt_id = p_client_attempt_id;

  if found then
    return jsonb_build_object(
      'status', 'duplicate_ignored',
      'attempt_id', v_existing.id,
      'client_attempt_id', p_client_attempt_id,
      'synced_at', v_existing.synced_at,
      'leaderboard_updated', false
    );
  end if;

  -- 4. Anti-abuse rate limiting (max 30 new attempts per minute per user)
  select count(*)
    into v_recent_count
    from public.quiz_attempts
   where user_id = v_user_id
     and synced_at > now() - interval '1 minute';

  if v_recent_count >= 30 then
    raise exception 'Rate limit exceeded: too many submissions in the last minute'
      using errcode = 'P0001';
  end if;

  -- 5. Ensure profile exists and resolve display_name
  if v_clean_display_name is not null then
    if char_length(v_clean_display_name) < 2 or char_length(v_clean_display_name) > 40 then
      raise exception 'display_name must be between 2 and 40 characters' using errcode = '22023';
    end if;

    insert into public.profiles (id, display_name)
    values (v_user_id, v_clean_display_name)
    on conflict (id) do update
      set display_name = excluded.display_name,
          updated_at = now()
    returning display_name into v_display_name;
  else
    select display_name
      into v_display_name
      from public.profiles
     where id = v_user_id;

    if not found then
      v_display_name := 'Learner-' || left(replace(v_user_id::text, '-', ''), 6);
      insert into public.profiles (id, display_name)
      values (v_user_id, v_display_name)
      on conflict (id) do nothing;
    end if;
  end if;

  -- 6. Insert attempt (ON CONFLICT guards concurrent duplicate retries)
  insert into public.quiz_attempts (
    client_attempt_id,
    user_id,
    study_id,
    quiz_id,
    quiz_category,
    score,
    max_score,
    duration_seconds,
    completed_at,
    synced_at
  )
  values (
    p_client_attempt_id,
    v_user_id,
    v_clean_study_id,
    case when v_quiz.quiz_id is not null then v_quiz.quiz_id else null end,
    p_quiz_category,
    p_score,
    p_max_score,
    p_duration_seconds,
    p_completed_at,
    v_synced_at
  )
  on conflict (user_id, client_attempt_id) do nothing
  returning id into v_attempt_id;

  if v_attempt_id is null then
    select id, synced_at
      into v_existing
      from public.quiz_attempts
     where user_id = v_user_id
       and client_attempt_id = p_client_attempt_id;

    return jsonb_build_object(
      'status', 'duplicate_ignored',
      'attempt_id', v_existing.id,
      'client_attempt_id', p_client_attempt_id,
      'synced_at', v_existing.synced_at,
      'leaderboard_updated', false
    );
  end if;

  -- 7. Upsert leaderboard entry if this is a new personal best
  insert into public.leaderboard_entries (
    user_id,
    display_name,
    study_id,
    quiz_category,
    best_score,
    max_score,
    best_duration_seconds,
    achieved_at,
    updated_at
  )
  values (
    v_user_id,
    v_display_name,
    v_clean_study_id,
    p_quiz_category,
    p_score,
    p_max_score,
    p_duration_seconds,
    p_completed_at,
    v_synced_at
  )
  on conflict (user_id, study_id, quiz_category) do update
    set display_name = excluded.display_name,
        best_score = excluded.best_score,
        max_score = excluded.max_score,
        best_duration_seconds = excluded.best_duration_seconds,
        achieved_at = excluded.achieved_at,
        updated_at = excluded.updated_at
    where (excluded.best_score > public.leaderboard_entries.best_score)
       or (
         excluded.best_score = public.leaderboard_entries.best_score
         and (excluded.best_score::numeric / excluded.max_score::numeric)
             > (public.leaderboard_entries.best_score::numeric / public.leaderboard_entries.max_score::numeric)
       )
       or (
         excluded.best_score = public.leaderboard_entries.best_score
         and (excluded.best_score::numeric / excluded.max_score::numeric)
             = (public.leaderboard_entries.best_score::numeric / public.leaderboard_entries.max_score::numeric)
         and excluded.best_duration_seconds is not null
         and (
           public.leaderboard_entries.best_duration_seconds is null
           or excluded.best_duration_seconds < public.leaderboard_entries.best_duration_seconds
         )
       );

  get diagnostics v_recent_count = row_count;
  v_leaderboard_updated := (v_recent_count > 0);

  -- 8. Update sync checkpoint if device_id was supplied
  if v_clean_device_id is not null and char_length(v_clean_device_id) <= 128 then
    insert into public.sync_checkpoints (
      user_id,
      device_id,
      last_synced_at,
      last_client_attempt_id,
      synced_attempt_count,
      app_version
    )
    values (
      v_user_id,
      v_clean_device_id,
      v_synced_at,
      p_client_attempt_id,
      1,
      p_app_version
    )
    on conflict (user_id, device_id) do update
      set last_synced_at = excluded.last_synced_at,
          last_client_attempt_id = excluded.last_client_attempt_id,
          synced_attempt_count = public.sync_checkpoints.synced_attempt_count + 1,
          app_version = coalesce(excluded.app_version, public.sync_checkpoints.app_version),
          updated_at = now();
  end if;

  return jsonb_build_object(
    'status', 'inserted',
    'attempt_id', v_attempt_id,
    'client_attempt_id', p_client_attempt_id,
    'synced_at', v_synced_at,
    'leaderboard_updated', v_leaderboard_updated
  );
end;
$$;

revoke all on function public.submit_quiz_attempt(
  uuid, text, public.quiz_category, integer, integer, timestamptz, text, integer, text, text, text
) from public;

grant execute on function public.submit_quiz_attempt(
  uuid, text, public.quiz_category, integer, integer, timestamptz, text, integer, text, text, text
) to authenticated;

commit;
