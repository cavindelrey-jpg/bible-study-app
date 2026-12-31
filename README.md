# Bible Study App (Book of Joshua — Revision & Quizzes)

An offline-first Flutter Android application built around the 11 Bible Studies on the Book of Joshua (`content/bible_studies.md`), with 550 source-grounded quizzes (MCQ, verbatim structural memorisation, and daily unlocked activities), local SQLite persistence, and optional Supabase cloud sync & leaderboard.

---

## Architecture

- **Offline-First Flutter Core (`lib/`):**
  - **Content Bundle:** `assets/data/studies_and_quizzes.json` (bundled locally; loaded offline by `ContentLoader`).
  - **Local Persistence:** SQLite (`sqflite`) via `DatabaseService` storing user profile (`display_name`, `onboarding_completed`), quiz attempts, scores, completion status, daily unlock records, and a persistent offline sync queue.
  - **Verbatim Memorisation Engine:** `TextComparisonEngine` performs word-level diffing (missing, extra, replaced, misordered words, punctuation issues, incomplete sentences) and transparent accuracy scoring against the authoritative original text.
  - **Daily Unlock Engine:** `DailyUnlockService` enforces a max of 3 daily activities per calendar day, preserves completed history, allows revisiting previously unlocked activities, and guards against local clock rollbacks.
  - **Optional Cloud Sync:** `SupabaseSyncService` reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` via `--dart-define`. When unset or offline, the app runs seamlessly in offline-only mode.
- **UI/UX (`lib/theme/`, `lib/widgets/`, `lib/screens/`):**
  - Calm, academic warm-paper palette (`#FAF8F5` background, `#FFFFFF` surfaces, `#1A1918` ink, `#9E1B1B`/`#A80D0D` crimson accent derived from `assets/branding/logo.png`).
  - 5-tab navigation: **Home**, **Studies**, **Daily**, **Progress**, **Leaderboard**, plus dedicated Study Reader, Quiz Pack, MCQ, and Structural Memorisation screens.

---

## Content Inventory

See [`docs/CONTENT_INVENTORY.md`](docs/CONTENT_INVENTORY.md) for the full audit.
- **11 Bible Studies** (Bible Study 2 through Bible Study 12, Joshua 1:10–10:27) + Front Matter (Acknowledgment, Editorial, Introduction, Comparing Moses and Joshua).
- **550 Source-Grounded Quizzes:**
  - 220 Multiple-Choice Questions (20 per study)
  - 220 Verbatim Structural Memorisation exercises (20 per study)
  - 110 Daily Activities (10 per study)

---

## Supabase Schema

See [`docs/SUPABASE_SCHEMA.md`](docs/SUPABASE_SCHEMA.md) and [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql).
- Tables: `profiles`, `studies`, `quizzes`, `quiz_attempts`, `leaderboard_entries`, `sync_checkpoints`.
- Public view: `leaderboard_view` (no `user_id` exposed).
- Validated RPC: `submit_quiz_attempt(...)` with idempotency (`client_attempt_id`), bounds validation, and rate limiting.

---

## Testing & CI Build

- **Unit & Widget Tests (`test/`):**
  - `test/content_loader_test.dart`
  - `test/text_comparison_engine_test.dart`
  - `test/daily_unlock_service_test.dart`
  - `test/widget_test.dart`
- **GitHub Actions CI (`.github/workflows/build-apk.yml`):**
  - Runs on `ubuntu-latest` with Temurin Java 17 and Flutter `3.47.6` (`stable`).
  - Generates undistorted PNG launcher icons from `assets/branding/logo.png`.
  - Runs `flutter pub get`, `flutter analyze`, `flutter test`.
  - Builds ARM64 release APK:
    ```bash
    flutter build apk --release --target-platform android-arm64 --split-per-abi
    ```
  - Verifies `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` with `apksigner verify --verbose` and `aapt2 dump badging`.
  - Uploads artifact `bible-study-app-arm64-release`.

---

## Installing on Google Pixel 6 (ARM64)

1. Download `app-arm64-v8a-release.apk` from the GitHub Actions artifact `bible-study-app-arm64-release` (or `/root/releases/bible-study-app-arm64-v8a-release.apk` once downloaded).
2. Transfer the APK to your Google Pixel 6 (USB, ADB `adb install -r app-arm64-v8a-release.apk`, or direct download).
3. If sideloading directly on the device, allow **Install unknown apps** for your file manager/browser when prompted, then tap **Install**.
4. Built with `useLegacyPackaging = true`, v1+v2+v3 APK signing, `compileSdk`/`targetSdk = 36`, `minSdk = 24`, and `arm64-v8a` ABI for clean installation on Pixel 6.
