# Changelog

All notable changes to **Consistently** are documented here.

## [1.0.0+1] — 2027-01-01

### Added
- **Minimal Mode (Progressive Disclosure):** `minimalModeEnabled` defaults to `true` for fresh installs and `false` for upgrading users so existing data stays visible. Individual toggles under **Settings → Workspace / Modules** for Goals card on Today, Top 3 Priorities, Evening Check-in, Mood & Energy, and Exam Mode, plus a subtle Day 7+ unlock nudge.
- **1–3 Keystone Habits Guardrail:** Optional skippable onboarding habit-starter step recommending 1–3 keystone habits for the first 21 days, with a calm, non-blocking inline tip when adding a 4th+ habit during onboarding or the first 7 days.
- **Never Miss Twice Rescue Banner & 2-Min Focus Handoff:** Pure-Dart `YesterdayMissDetector` (respects weekday schedules, `times_per_week`, paused Exam Mode days, skips, and 2/month freeze cap) surfaces missed habits at the top of Today with 1-tap **Do full habit** / **Hard Day win** actions, plus **Start 2 min** handoff straight into a 120s wall-clock Focus session with **Keep going (+10 min)** / **Mark done** prompts.
- **Time-of-Day Buckets & Visible Anchor Cues:** Drift `schemaVersion` bumped to `10` (`habits.time_of_day`: `morning`/`afternoon`/`evening`/`anytime`, defaulting to `anytime` with backward-compatible v1–v9 JSON backup import). Collapsible Today buckets with drag-to-reorder and muted cue text beneath titles.
- **Rolling 21-Day Momentum & Lock-In Grid:** Pure-Dart `RollingMomentumCalculator` and color-blind-safe `LockIn21GridCard` (completed, Hard Day win, partial, missed, paused, empty) with icon/semantic cues.
- **Weekly Pattern Autopsy & Sunday Reset:** 100% local pure-Dart 7-day analysis (`WeeklyAutopsyEngine`, zero AI/network, never accesses `mood_logs`) with a compact 2-step reset sheet (**Your Week in Proof** → **One System Fix**) on week-end day and in Stats.
- **Identity Statement & Calm Friction Wall:** Local `identity_statement` setting (included in JSON export/import, optional on onboarding, editable in Settings) displayed in the Skip friction wall (**Do 2 min instead**, **Use Hard Day target**, **Skip for today**) and on Today after 2 consecutive unpaused missed days.
- **Branding & Polish:** 1024×1024 app launcher icons (Android adaptive/standard, iOS, macOS, Windows) and native splash screens (Android 12+, iOS); neutral translucent hover overlays and high-contrast `Switch` thumb/track colors in dark & light themes; Hindi labeled `हिन्दी (Beta)` until human review completes; Android Gradle wrapper upgraded to `9.3.1` with untracked `key.properties` signing support.

### Fixed
- Disposed dialog `TextEditingController`s inside `State.dispose()` to eliminate `_dependents.isEmpty` assertion on save.
- Replaced deprecated `onReorder` callbacks with `onReorderItem` in `today_screen.dart` and `daily_top3_card.dart`.

## [Unreleased]

### Added
- **Phase 10B — Optional sign-in (feature-flagged, guest-by-default):** Added `docs/AUTH_DESIGN.md`, draft `docs/TERMS.md`, `AuthService` (Email 6-digit OTP, Google, Apple on iOS per Guideline 4.8, sign-out keeping local data, delete-account hook), and feature-flagged `AccountSyncSection` in Settings (completely hidden when `ENABLE_CLOUD_SYNC=false`). Tested with `FakeAuthClient`; live SDK wiring pending console keys (`UNVERIFIED`).
- **Phase 20 — Energy & mood check-in:** On-device-only `mood_logs` (`1–5` scale, icons + text + semantics), `"How are you today?"` chip on Today, past-day editing from Calendar, and factual Stats insights card (`>= 14` entries: avg energy by weekday + mood on `>=80%` vs `<80%` completion days). Privacy documented in `docs/PRIVACY.md`.
- Drift `schemaVersion` bumped from `8` to `9` (`mood_logs` + v8→v9 migration).
- JSON backup export/import bumped to `schemaVersion: 9` (continues importing v1–v8; `deleteAllData()` clears `mood_logs`).
- **Phase 19 — Cue & why prompts:** Optional `habits.cue_text` (max 80 chars, e.g. `"After dinner, at my desk"`) displayed on habit cards and Habit Detail, plus a once-per-day skip sheet showing `why_note` (`"I'll do it"` / `"Skip anyway"`). Freeze flow and notification text unchanged.
- Drift `schemaVersion` bumped from `7` to `8` (`habits.cue_text` + v7→v8 migration).
- JSON backup export/import bumped to `schemaVersion: 8` (continues importing v1–v7).
- **Phase 18 — Exam Mode:** Optional `pausedDates` in `StreakEngine` (`DayOutcome.paused`, all existing engine tests unchanged), `exam_modes` & `habit_pauses` tables, Today countdown banner, collapsed `"Paused for exams"` section, end-early support, and 3 generic exam presets (`Revise syllabus`, `Solve previous-year papers`, `Mock test`).
- Drift `schemaVersion` bumped from `6` to `7` (`exam_modes`, `habit_pauses` + v6→v7 migration).
- JSON backup export/import bumped to `schemaVersion: 7` (continues importing v1–v6) and `deleteAllData()` clears both tables.
- English/Hindi Exam Mode localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- **Phase 17 — Daily Top 3 & evening check-in:** Collapsible Top 3 card on Today (max 3 priorities/date, reorder, check-off, soft delete; separate from streaks), 30-second evening check-in screen with optional blocker tag & note (gentle prompt after 18:00 local time), and pure-Dart factual insights (7-day priority rate, 30-day top blocker when `>= 7` check-ins have a blocker).
- Drift `schemaVersion` bumped from `5` to `6` (`daily_priorities`, `evening_checkins` + v5→v6 migration).
- JSON backup export/import bumped to `schemaVersion: 6` (continues importing v1–v5) and `deleteAllData()` clears both tables.
- English/Hindi Top 3 & check-in localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- **Phase 16 — Milestones & self-set rewards:** Streak thresholds `7, 21, 30, 66, 100` days (`habit_milestones`, created lazily). Once-only calm celebration sheet respecting reduce-motion; silent marking on backfill/import; editable rewards (max 80 chars) on Habit Detail.
- Drift `schemaVersion` bumped from `4` to `5` (`habit_milestones` + v4→v5 migration).
- JSON backup export/import bumped to `schemaVersion: 5` (continues importing v1–v4) and `deleteAllData()` clears `habit_milestones`.
- English/Hindi Milestones localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- **Phase 15 — Hard Day mode (anti-guilt):** Toggle on Today header (max 4/month, first-time explanation sheet) lowers count/timed targets to custom `tiny_target` or `max(1, ceil(target / 3))`. Logs meeting the reduced target set `status = done, tiny = true` while `StreakEngine` remains unchanged. Heatmap tooltips, calendar day sheet, and screen-reader labels honestly show `"Done (hard day)"`; Stats tracks `"Hard-day completions"`.
- Drift `schemaVersion` bumped from `3` to `4` (`habits.tiny_target`, `habit_logs.tiny`, `hard_days` + v3→v4 migration).
- JSON backup export/import bumped to `schemaVersion: 4` (continues importing v1–v3 backups) and `deleteAllData()` clears `hard_days`.
- English/Hindi Hard Day localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- **Phase 14 — Goals with deadline countdown:** Goals screen, Add/Edit modal (rejects past dates on creation), Goal detail screen, and compact Today nearest-deadline card. Pure-Dart `GoalProgressCalculator` computes factual `daysLeft`, `elapsedFraction`, and mean 30-day consistency from the Phase 2 streak engine (archived/deleted habits excluded from consistency, link history kept).
- Drift `schemaVersion` bumped from `2` to `3` (`goals`, `goal_habits` + partial unique index on non-deleted links + v2→v3 migration).
- JSON backup export/import bumped to `schemaVersion: 3` (continues importing v1 and v2 backups) and `deleteAllData()` clears `goal_habits` and `goals`.
- English/Hindi Goals localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).
- **Phase 13 — Focus Sessions:** Pomodoro timer (`25/5`, `50/10`, custom `5–180` min) opened from Today AppBar, linked to timed habits or Free focus. Wall-clock remaining timer, distraction counter, overdue auto-complete on launch, midnight-safe `local_date` crediting (`>= 60s` credits `round(actual/60)` minutes), and Stats Focus summary card.
- Drift `schemaVersion` bumped from `1` to `2` (`focus_sessions` table + v1→v2 migration).
- JSON backup export/import bumped to `schemaVersion: 2` (continues importing v1 backups) and `deleteAllData()` clears `focus_sessions`.
- English/Hindi Focus localization keys (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`).

## [0.1.0+1] — 2026-12-22 (Initial Beta)

### Added
- Offline-first Drift/SQLite data layer (`habits`, `habit_logs`, `settings`) with UUID primary keys, soft deletes, `YYYY-MM-DD` date strings, and unique `(habit_id, date)` constraint.
- Pure-Dart streak & stats engine supporting daily, weekday, and `times_per_week` schedules, skip days, 2/month freeze cap, leap days, pending today, and bounce-back detection.
- Today screen with one-tap `yes_no`, inline `count` stepper, `timed` minutes input, quick actions sheet (skip/freeze/note), bounce-back banner, starter habits empty state, and drag-to-reorder.
- Habit management: Add/Edit form modal (sheet on mobile, dialog on desktop), live preview card, 6 presets (including AKTU exam prep), Habit Detail screen, archive/unarchive, and delete confirmation.
- Stats & Calendar screens: plain-grid 90-day color-blind-safe heatmap, 7/30/90 completion rates, best/worst weekday, month calendar with editable day detail sheet.
- Smart local reminder planner (`ReminderPlanner`) capped at **64 nearest upcoming slots** for iOS compatibility, deterministic FNV-1a IDs, and Android `POST_NOTIFICATIONS` + reboot receiver manifest setup.
- Settings, versioned JSON backup (`schemaVersion: 1`), RFC-4180 CSV export, strictly validated transactional JSON import (merge/replace), and double-confirmed wipe.
- 3-screen skippable onboarding + English/Hindi `gen-l10n` ARBs (Hindi marked machine-drafted / `UNVERIFIED` in `docs/L10N_REVIEW.md`) + 200% text scaling checks.
- Desktop quick-log module (`tray_manager`, `window_manager`, configurable conflict-safe `hotkey_manager` shortcut defaulting to `Cmd/Ctrl + Shift + K`) and mobile widget bridge (`home_widget`).
- Feature-flagged (`ENABLE_CLOUD_SYNC=false`, `ENABLE_AI=false`) design specs and pure-Dart engines for optional sync, challenges, and opt-in AI.
- Automated PR CI workflow and tag-based multi-platform release workflow.

### Known Unverified Items
- Native device runtime QA pending on macOS, Android, iOS, Windows, and Linux.
- Human review pending for machine-drafted Hindi translations.
- Brand icon (`assets/brand/icon.png`) and native splash generation pending final artwork.
