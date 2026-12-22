# Exam Mode — Design Document (Phase 18)

> **Status:** PROPOSED — awaiting user approval before any code changes.
> **Scope:** Offline-first only. No network code, no hardcoded university exam dates or AKTU-specific facts.

---

## 1. Goals & Principles

- Let students temporarily pause non-study habits during an exam period without breaking streaks or distorting completion rates.
- Keep **all existing `StreakEngine` behavior 100% unchanged** when `pausedDates` is empty.
- Be completely honest: paused days appear distinctly on the heatmap with tooltip and screen-reader labels (`"Paused"`).
- Allow logging a paused habit anyway as a normal `done` log.

---

## 2. Database Schema (Drift `schemaVersion = 7`)

Both tables follow the sync-ready rules in `AGENTS.md`: client-generated UUID `id`, `created_at`, `updated_at`, nullable `deleted_at`.

### `exam_modes`
| Column | Type | Notes |
|--------|------|-------|
| `id` | `TEXT PK` | Client-generated UUID |
| `name` | `TEXT NOT NULL` | Default `"Exams"`, 1–60 chars |
| `exam_date` | `TEXT NOT NULL` | Local calendar day `"YYYY-MM-DD"` (must be `>= today` on activation) |
| `start_date` | `TEXT NOT NULL` | Local calendar day `"YYYY-MM-DD"` when activated |
| `status` | `TEXT NOT NULL` | Enum wire value: `'active'` \| `'ended'` |
| `created_at` | `INTEGER NOT NULL` | UTC timestamp |
| `updated_at` | `INTEGER NOT NULL` | UTC timestamp |
| `deleted_at` | `INTEGER NULL` | Soft delete |

**Constraint:** Only **one** active (`status = 'active' AND deleted_at IS NULL`) exam mode at a time, enforced inside `ExamModeRepository.activate(...)` transaction.

### `habit_pauses`
| Column | Type | Notes |
|--------|------|-------|
| `id` | `TEXT PK` | Client-generated UUID |
| `habit_id` | `TEXT NOT NULL FK` | References `habits(id)` |
| `exam_mode_id` | `TEXT NOT NULL FK` | References `exam_modes(id)` |
| `start_date` | `TEXT NOT NULL` | Inclusive `"YYYY-MM-DD"` |
| `end_date` | `TEXT NOT NULL` | Inclusive `"YYYY-MM-DD"` |
| `created_at` | `INTEGER NOT NULL` | UTC timestamp |
| `updated_at` | `INTEGER NOT NULL` | UTC timestamp |
| `deleted_at` | `INTEGER NULL` | Soft delete |

**Migration (`if (from < 7)`):**
- Create `exam_modes` and `habit_pauses`.
- Never modify migrations `from < 2` through `from < 6`.
- Add `migration_v6_to_v7_test.dart` upgrading a seeded v6 database without data loss.

---

## 3. Streak Engine Changes (Minimal & Backwards-Compatible)

In `app/lib/features/stats/domain/streak_models.dart`:
- Add `paused` to `enum DayOutcome`.

In `app/lib/features/stats/domain/streak_engine.dart`:
- Add an **optional** parameter to `StreakEngine.compute(...)`:
  ```dart
  static HabitStats compute(
    HabitScheduleInput habit,
    Iterable<HabitLogEntry> logs, {
    required String today,
    int weekStartDay = DateTime.monday,
    Set<String> pausedDates = const <String>{},
  })
  ```
- Add an **optional** parameter to `StreakEngine.computeOverallHeatmap(...)`:
  ```dart
  Map<String, Set<String>> pausedDatesByHabit = const <String, Set<String>>{},
  ```
- **Exact rules when `date` is in `pausedDates`:**
  1. **Log takes precedence:** If the user logs a paused habit anyway (`status = done`), count it as a normal `done` day (increments streak and completion count).
  2. **Streaks (`daily` and `weekdays`):** A paused day with no `done` log is treated like an unscheduled day — it **neither breaks nor adds** to `currentStreak` or `bestStreak`, and does **not** trigger `bounceBack`.
  3. **Completion rates (`7 / 30 / 90` days):** A paused day without a `done` log is **excluded from the denominator**.
  4. **Heatmap (`HeatmapDay`):** Uses `DayOutcome.paused` (distinct from `missed`, `skipped`, `frozen`, and `unscheduled`), with tooltip and screen-reader label `"Paused"`.
  5. **`times_per_week`:** A week where all days are paused is skipped (neither breaks nor adds). Otherwise, the week continues to be evaluated as usual.
- **Regression guarantee:** All existing Phase 2 tests in `streak_engine_test.dart` must pass **unchanged**. We will also add an explicit regression test proving empty `pausedDates` gives identical output to the pre-Phase-18 behavior.

---

## 4. Activation & End-Early Flows

### Activation
- User opens Exam Mode from a button/menu on Today or Settings.
- Inputs:
  - **Exam name** (default `"Exams"`, 1–60 chars).
  - **Exam date** (date picker; must be `today` or later).
  - **Keep-active habit picker** with all habits in the `"study"` category preselected.
- On confirm (single transaction):
  - Reject if another active `exam_modes` row already exists.
  - Insert `exam_modes(status: active, start_date: today, exam_date: examDate)`.
  - For every non-archived, non-deleted habit **NOT** in the keep-active selection, insert `habit_pauses(start_date: today, end_date: examDate)`.
  - After `exam_date`, pauses naturally expire and habits resume automatically on `exam_date + 1`.

### End exam mode early
- Sets `exam_modes.status = 'ended'`.
- For each associated `habit_pauses` row:
  - If `start_date == today`: soft-delete the pause row (`deleted_at = now`).
  - Else (`start_date < today`): clamp `end_date = LocalDate.addDays(today, -1)` so past paused days remain honestly recorded while today resumes immediately.

### Logging a paused habit
- Allowed normally from Today's collapsed `"Paused for exams"` section. Saves a normal `done` log in `habit_logs`.

---

## 5. UI & Presets

- **Today screen:**
  - When an active exam mode exists (`today <= exam_date`), show a compact countdown banner: `"N days to <name>"` (or `"<name> is today"` when `daysLeft == 0`) with an `"End early"` action.
  - Paused habits move into a **collapsed** `"Paused for exams"` section at the bottom of the habit list (still tappable to log normally).
- **Generic exam presets** (added to the existing presets list, NO university-specific dates or AKTU facts):
  - `"Revise syllabus"` (timed, 60 min, category `study`)
  - `"Solve previous-year papers"` (timed, 90 min, category `study`)
  - `"Mock test"` (count, 1, category `study`)
- **Heatmap:**
  - Distinct visual style (subtle dashed/tinted border, never color alone) + tooltip & semantics `"Paused"`.

---

## 6. Backup, Export/Import & Delete-All

- Bump `BackupService.currentSchemaVersion` from `6` to `7`.
- Include `examModes` and `habitPauses` in JSON export/import.
- Keep importing legacy schema versions `1..6`.
- `deleteAllData()` and `ImportMode.replace` wipe `habit_pauses` → `exam_modes` before `habits`.

---

## 7. Localization & Accessibility

- All new user-facing strings added to `app_en.arb` and `app_hi.arb` (Hindi marked `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- Semantics labels on the countdown banner, collapsed paused section, and paused heatmap cells.
- Tested at 200% text scale and without relying on color alone.

---

## 8. Test Plan

1. `streak_engine_test.dart` (existing tests pass **unchanged** + new paused-day tests: streak preservation, completion-rate denominator exclusion, `done` log overrides pause, `bounceBack` false, heatmap `DayOutcome.paused`, regression with empty `pausedDates`).
2. `exam_mode_repository_test.dart` (single active mode enforcement, keep-active preselection, end early when started today vs earlier, auto-resume after `exam_date`).
3. `migration_v6_to_v7_test.dart` (seeded v6 DB upgraded to v7 without data loss).
4. `backup_service_test.dart` (v7 round-trip, legacy v1–v6 import, `deleteAllData()` wipes `exam_modes` & `habit_pauses`).
5. Widget tests for Today countdown banner & collapsed `"Paused for exams"` section.
