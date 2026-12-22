# Architecture — Consistently

## 1. Tech stack

- **Flutter (stable)** & **Dart** — single codebase for Android, iOS, Windows, macOS, Linux.
- **Riverpod** — state management and dependency injection.
- **go_router** — declarative navigation across all app screens.
- **Drift + SQLite** — type-safe, offline-first local database (code generated via `build_runner`).
- **Material 3** — theming with custom design tokens matching `consistentlyapp.vercel.app`.
- **flutter_local_notifications** — per-habit local reminders with notification actions.
- **GitHub Actions** — automated Windows and Linux build workflows.
- **Deferred (post-MVP):** Supabase (optional auth & sync), Node.js backend (opt-in AI), Razorpay (payments).

---

## 2. Folder structure (feature-first)

```text
lib/
  main.dart
  app.dart
  core/
    database/         # Drift database definition, migrations, connection setup
    routing/          # go_router routes and navigation shell
    theme/            # Color tokens, typography, light/dark Material 3 ThemeData
    utils/            # Date helpers (local date keys), formatting, validators
    widgets/          # Shared reusable UI components
  features/
    onboarding/
      data/
      domain/
      presentation/
    today/
      data/
      domain/
      presentation/
    habits/
      data/           # Drift DAOs / repositories for habits & presets
      domain/         # Habit model, schedule rules, streak engine (pure Dart)
      presentation/   # Add/Edit habit, Habit detail, reorder UI
    stats/
      data/
      domain/         # Completion rate, heatmap level, weekday summaries
      presentation/   # Stats screen, 90-day heatmap, Calendar & day detail sheet
    reminders/
      data/           # Notification scheduler & permission wrapper
      domain/
      presentation/
    settings/
      data/           # Settings repository backed by `settings` table
      domain/
      presentation/   # Theme, accent, week start, language, export/import
    challenges/       # Phase 11 (later)
      data/
      domain/
      presentation/
    sync/             # Phase 10 (later)
      data/
      domain/
      presentation/
    ai/               # Phase 12 (later)
      data/
      domain/
      presentation/
test/
  features/
    habits/           # Exhaustive unit tests for streak & schedule engine
    stats/
    ...
```

> Folders for future phases (`challenges`, `sync`, `ai`) are created only when their phase begins.

---

## 3. Data model (Drift / SQLite)

### `habits`
| Column | Type | Notes |
|--------|------|-------|
| `id` | `text` / `int` PK | Unique identifier (exact key format confirmed in Phase 1) |
| `name` | `text` | Display name |
| `icon` | `text` | Icon identifier |
| `color` | `text` | Hex color or token key |
| `type` | `text` | `yes_no` \| `count` \| `timed` |
| `target_value` | `int` (nullable) | Target count or minutes (null for `yes_no`) |
| `schedule_type` | `text` | `daily` \| `weekdays` \| `times_per_week` |
| `schedule_days` | `text` (nullable) | Encoded weekdays (e.g., JSON list `[1,3,5]`) |
| `times_per_week` | `int` (nullable) | Target days per week for `times_per_week` |
| `reminder_time` | `text` (nullable) | Local time (`HH:mm`) |
| `archived` | `bool` | Default `false` (history preserved when archived) |
| `created_at` | `datetime` | Creation timestamp |

*(Note: optional `category`, `why_note`, and `sort_order` fields should be confirmed before Phase 1 migration.)*

### `habit_logs`
| Column | Type | Notes |
|--------|------|-------|
| `id` | `text` / `int` PK | Unique identifier |
| `habit_id` | FK → `habits.id` | Parent habit |
| `date` | `text` | Local calendar date (`YYYY-MM-DD`) — avoids timezone drift |
| `value` | `int` (nullable) | Logged count or minutes |
| `status` | `text` | `done` \| `skipped` \| `frozen` |
| `note` | `text` (nullable) | Optional daily note |
| `created_at` | `datetime` | Log timestamp |

- Enforce uniqueness on `(habit_id, date)` so each habit has at most one log per local day.
- Missed days are represented by the absence of a log on a scheduled past date (they stay visibly missed).

### `settings`
| Column | Type | Notes |
|--------|------|-------|
| `key` | `text` PK | Setting identifier (e.g., `theme_mode`, `accent`, `week_start`, `locale`, `color_blind_heatmap`) |
| `value` | `text` | Serialized value |

### Future tables (NOT in MVP)
- `mood_logs` (Phase 12)
- `challenges`, `challenge_members` (Phase 11)
- `user` / sync metadata columns (Phase 10)

---

## 4. State management approach

- **Single source of truth:** Drift reactive streams (`watch()`) expose database state cleanly.
- **Riverpod providers:**
  - Data layer providers expose the Drift database and repositories.
  - Domain services (streak calculation, schedule matching, stats aggregation) live as pure Dart functions/classes, testable without Flutter widgets or database mocks.
  - Presentation providers combine streams + domain logic for each screen (e.g., Today's scheduled habits + completion % + bounce-back flag).
- Generated code (Drift, Riverpod generators if used) must always come from `build_runner`, never hand-written.

---

## 5. Key architectural decisions

1. **Offline-first & zero network in MVP:** The app must work fully with airplane mode enabled. No HTTP clients, analytics SDKs, or auth flows are added before Phase 10.
2. **Local date keys (`YYYY-MM-DD`):** Storing habit log dates as local calendar strings prevents streak bugs across timezones and daylight saving changes.
3. **Pure-Dart streak engine:** Streak calculation (scheduled days, skips, monthly freeze cap of 2, missed days, bounce-back detection) is isolated in `domain/` with comprehensive unit tests before any UI depends on it.
4. **Honesty over gamification:** Unlogged scheduled past days are always rendered as missed. Freezes are capped at 2 per habit per calendar month.
5. **Security for AI (Phase 12):** AI calls go through our own backend so API keys are never bundled inside the Flutter client.
6. **Exact packages via CLI:** Packages are added with `flutter pub add <name>` rather than hand-typed versions.
7. **Drift `schemaVersion = 2` (Phase 13):** Added `focus_sessions` (`id`, `habit_id` nullable FK to `habits`, `started_at` UTC, `planned_seconds`, `actual_seconds`, `status` [`running` | `completed` | `stopped_early`], `distraction_count`, `local_date` `"YYYY-MM-DD"`, `created_at`, `updated_at`, `deleted_at`). Backup export/import bumped to `schemaVersion = 2` while retaining backwards-compatible import of v1 backups. Pure-Dart `FocusSessionStateMachine` lives in `lib/features/focus/domain/`.
8. **Drift `schemaVersion = 3` (Phase 14):** Added `goals` (`id`, `title`, `notes`, `target_date`, `archived`, `completed_at`, timestamps, `deleted_at`) and `goal_habits` (`id`, `goal_id`, `habit_id`, timestamps, `deleted_at`) with partial unique index `idx_goal_habits_active_unique` on `(goal_id, habit_id) WHERE deleted_at IS NULL`. Backup export/import bumped to `schemaVersion = 3` (still imports v1 and v2). Pure-Dart `GoalProgressCalculator` lives in `lib/features/goals/domain/`.
9. **Drift `schemaVersion = 4` (Phase 15):** Added `habits.tiny_target` (nullable int), `habit_logs.tiny` (bool, default `false`), and `hard_days` (`id`, `date`, timestamps, `deleted_at`) with partial unique index `idx_hard_days_active_date` on `date WHERE deleted_at IS NULL`. Backup export/import bumped to `schemaVersion = 4` (still imports v1–v3). Pure-Dart `HardDayPolicy` lives in `lib/features/today/domain/`. `StreakEngine` rules are unchanged.
10. **Drift `schemaVersion = 5` (Phase 16):** Added `habit_milestones` (`id`, `habit_id`, `threshold`, `reward_text`, `reached_on`, timestamps, `deleted_at`) with partial unique index `idx_habit_milestones_active_unique` on `(habit_id, threshold) WHERE deleted_at IS NULL`. Backup export/import bumped to `schemaVersion = 5` (still imports v1–v4). Pure-Dart `MilestoneEngine` lives in `lib/features/milestones/domain/`.
11. **Drift `schemaVersion = 6` (Phase 17):** Added `daily_priorities` (max 3 non-deleted per date enforced in `CheckinRepository`) and `evening_checkins` (partial unique index `idx_evening_checkins_active_date` on `date WHERE deleted_at IS NULL`). Backup export/import bumped to `schemaVersion = 6` (still imports v1–v5). Pure-Dart `CheckinInsightsCalculator` lives in `lib/features/checkin/domain/`.
12. **Drift `schemaVersion = 7` (Phase 18):** Added `exam_modes` and `habit_pauses`. `StreakEngine` accepts optional `pausedDates` (backwards-compatible default empty). Backup export/import bumped to `schemaVersion = 7` (still imports v1–v6).
13. **Drift `schemaVersion = 8` (Phase 19):** Added `habits.cue_text` (nullable text, max 80 chars). Backup export/import bumped to `schemaVersion = 8` (still imports v1–v7). Once-per-day skip prompt state lives in `whyPromptShownProvider`.
14. **Drift `schemaVersion = 9` (Phase 20):** Added `mood_logs` (`id`, `date`, `mood` `1..5`, `energy` `1..5`, timestamps, `deleted_at`) with partial unique index `idx_mood_logs_active_date`. Backup export/import bumped to `schemaVersion = 9` (still imports v1–v8). Pure-Dart `MoodInsightsCalculator` lives in `lib/features/mood/domain/`.
