# Supabase Backend Schema & Deployment Report

## 1. Environment Investigation & Deployment Status

**Deployment Status:** **NOT DEPLOYED (Credentials & CLI Missing)**

The following checks were executed in this environment before attempting deployment:

| Check | Result |
| --- | --- |
| `which supabase` | Not installed |
| `which psql` | Not installed |
| Environment variables (`SUPABASE_*`, `DATABASE_URL`, `PG*`) | None set |
| `~/.supabase` and `~/.config/supabase` | Do not exist |
| `/root/.gemini/antigravity-cli` / `/root/.config/antigravity` MCP configs | No Supabase MCP server or tokens configured |
| `/root/bible-study-app/.env*` | None present |

No live Supabase project credentials or access tokens are available in this environment, so `001_initial_schema.sql` has **not** been deployed or verified against a live database. No secrets or placeholder keys have been committed to the repository.

---

## 2. Schema Overview

Migration file: [`supabase/migrations/001_initial_schema.sql`](../supabase/migrations/001_initial_schema.sql)

### Identity Model (Anonymous Auth + Display Name)
- The Flutter app signs in via **Supabase Anonymous Auth** (`supabase.auth.signInAnonymously()`), which issues a signed JWT with a unique `auth.uid()`.
- `public.profiles` maps `auth.uid()` 1:1 to a user-chosen `display_name` (2–40 trimmed characters).
- **Display name alone is never authentication.** All private reads and writes are gated by `auth.uid()`.

### Tables & Views

| Object | Type | Purpose |
| --- | --- | --- |
| `public.quiz_category` | Enum | `'mcq'`, `'structural'`, `'daily'` |
| `public.profiles` | Table | Maps `auth.users.id` (`auth.uid()`) to `display_name` and `is_anonymous`. |
| `public.studies` | Table | Optional reference metadata for Bible studies (local JSON bundle remains primary source of truth). |
| `public.quizzes` | Table | Optional reference metadata for quiz packs (`study_id`, `category`, `max_score`, `question_count`). |
| `public.quiz_attempts` | Table | Private per-user attempt log with `UNIQUE (user_id, client_attempt_id)` for idempotency. |
| `public.leaderboard_entries` | Table | Best score per `(user_id, study_id, quiz_category)`, updated exclusively by `submit_quiz_attempt()`. |
| `public.leaderboard_view` | View | Public ranked leaderboard (`security_invoker = true`) exposing `study_id`, `study_title`, `quiz_category`, `display_name`, `score`, `max_score`, `accuracy_pct`, `duration_seconds`, `achieved_at`, and `rank` (`dense_rank()`). |
| `public.sync_checkpoints` | Table | Per-user, per-device offline sync cursor (`last_synced_at`, `last_client_attempt_id`, `synced_attempt_count`, `app_version`). |

---

## 3. Row Level Security (RLS) & Privilege Matrix

RLS is enabled on all 6 tables. Direct `INSERT`/`UPDATE`/`DELETE` privileges on `studies`, `quizzes`, `quiz_attempts`, and `leaderboard_entries` are revoked from `anon` and `authenticated`.

| Table / View | `anon` | `authenticated` |
| --- | --- | --- |
| `public.profiles` | No access | `SELECT`, `INSERT`, `UPDATE` own row only (`id = auth.uid()`) |
| `public.studies` | `SELECT` where `is_active = true` | `SELECT` where `is_active = true` |
| `public.quizzes` | `SELECT` where `is_active = true` | `SELECT` where `is_active = true` |
| `public.quiz_attempts` | No access | `SELECT` own rows only (`user_id = auth.uid()`); writes via RPC only |
| `public.leaderboard_entries` | `SELECT` (read-only) | `SELECT` (read-only); writes via RPC only |
| `public.leaderboard_view` | `SELECT` (public ranking fields only, no `user_id`) | `SELECT` (public ranking fields only, no `user_id`) |
| `public.sync_checkpoints` | No access | `SELECT`, `INSERT`, `UPDATE` own rows only (`user_id = auth.uid()`) |

---

## 4. Sync, Idempotency & Anti-Abuse Design

All quiz attempt submissions go through `public.submit_quiz_attempt(...)` (`SECURITY DEFINER`, `EXECUTE` granted only to `authenticated`):

1. **Authentication:** Rejects unauthenticated calls (`auth.uid() is null`).
2. **Server-Side Validation:**
   - Enforces `study_id` length (1–100), `quiz_category` enum, `max_score` (1–1000), `0 <= score <= max_score`, `duration_seconds` (0–86400), and `completed_at` bounds (not >10 min in the future).
   - If `p_quiz_id` matches a seeded row in `public.quizzes`, verifies `quiz_category` and `max_score <= quizzes.max_score`.
3. **Idempotency (`client_attempt_id`):**
   - The client generates a UUID v4 (`client_attempt_id`) when a quiz attempt finishes offline and stores it locally.
   - Retrying the same submission returns `{"status": "duplicate_ignored", ...}` cleanly without duplicating rows or tripping rate limits.
4. **Rate Limiting:**
   - Limits each user to **30 new submissions per minute** (sufficient for offline batch catch-up while blocking automated spam).
5. **Leaderboard Integrity:**
   - `leaderboard_entries` is updated only when the new attempt beats the user's existing best score (tie-broken by accuracy percentage, then faster `duration_seconds`).
   - Updating `profiles.display_name` automatically propagates to `leaderboard_entries` via `trg_profiles_sync_leaderboard_name`.

---

## 5. v3.0.0 Extensions — Vouchers, Families, Roles & Scoped Leaderboards

Migration file: [`supabase/migrations/002_v3_vouchers_families_leaderboards.sql`](../supabase/migrations/002_v3_vouchers_families_leaderboards.sql)

### New Enums & Profile Columns
- `public.member_family`: `'faith'`, `'love'`, `'hope'`, `'peace'`, `'humility'`
- `public.member_role`: `'brother'`, `'sister'`
- `public.profiles` extended with:
  - `voucher_code text unique` (validated `^CYB[0-9]{6}$`)
  - `primary_study_id text`
  - `family public.member_family`
  - `member_role public.member_role`

### Vouchers (`public.vouchers` + `public.claim_voucher`)
- `public.vouchers(code text primary key, is_active boolean, claimed_by uuid references auth.users(id), claimed_at timestamptz, created_at timestamptz)`
- RLS enabled: `authenticated` users can only `SELECT` rows where `claimed_by = auth.uid()`. Direct `INSERT`/`UPDATE`/`DELETE` is revoked.
- `public.claim_voucher(p_code text)` (`SECURITY DEFINER`, `authenticated` only):
  - Normalizes input (uppercase, strips spaces/hyphens) and validates the offline-compatible CYB checksum (`((d1+d2+d3+d4+d5) * 7 + 3) % 10 == d6`).
  - Atomically claims an unused active voucher (or registers & claims an offline-issued valid CYB code), binds `profiles.voucher_code`, and returns idempotent status if already claimed by the same user.

### Scoped Public Leaderboard Views (No `user_id` or `voucher_code` Exposed)
`public.leaderboard_entries` now carries `family` and `member_role` (kept synchronized automatically via triggers on `profiles` and `leaderboard_entries`), powering four `security_invoker = true` public views:

| View | Scope | Ranking Partition |
| --- | --- | --- |
| `public.leaderboard_view` | Per Study & Quiz Category | `(study_id, quiz_category)` |
| `public.leaderboard_general_view` | General (Overall) | Global across all studies |
| `public.leaderboard_family_view` | Per Family (`faith`, `love`, `hope`, `peace`, `humility`) | `family` |
| `public.leaderboard_role_view` | Brother / Sister (`brother`, `sister`) | `member_role` |

---

## 6. How to Deploy & Verify Once Credentials Are Available

1. **Provide credentials** (never commit to git):
   - Set `SUPABASE_ACCESS_TOKEN` and link the project, or provide `DATABASE_URL` (PostgreSQL connection string).
   - Enable **Anonymous Sign-Ins** in Supabase Dashboard → Authentication → Providers.
2. **Deploy migrations:**
   ```bash
   supabase link --project-ref <PROJECT_REF>
   supabase db push
   ```
   *(Or run `psql "$DATABASE_URL" -f supabase/migrations/001_initial_schema.sql` followed by `002_v3_vouchers_families_leaderboards.sql`.)*
3. **Pass public anon credentials to Flutter at build time** (via `--dart-define`, never hardcoded in git):
   ```bash
   flutter build apk --release --target-platform android-arm64 --split-per-abi \
     --dart-define=SUPABASE_URL=https://<PROJECT_REF>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<PUBLIC_ANON_KEY>
   ```
4. **Live verification checklist:**
   - Confirm all 6 tables, `leaderboard_view`, and `submit_quiz_attempt` exist.
   - Sign in anonymously as User A and User B; call `submit_quiz_attempt` twice with the same `client_attempt_id` and verify the second call returns `duplicate_ignored`.
   - Verify User B cannot `SELECT` User A's rows from `quiz_attempts`, `profiles`, or `sync_checkpoints`.
   - Verify `SELECT * FROM leaderboard_view` returns ranked public fields (`display_name`, `score`, `study_title`, `quiz_category`, `rank`) without exposing `user_id`.
   - Verify invalid inputs (`score > max_score`, negative score, invalid category) are rejected.
