# Roadmap — Consistently

Build one phase per session, in order. Follow the Accuracy Rules in [AGENTS.md](../AGENTS.md) and end every phase with a **DONE REPORT**.

> Do not implement anything from a later phase. Capture out-of-scope ideas in `docs/IDEAS.md`.

---

## Phase 0 — Setup & design system
**Goal:** Initialize the Flutter project, configure core dependencies, routing skeleton, and Material 3 theme matching `consistentlyapp.vercel.app`.

**Tasks:**
- [ ] Create the Flutter project for Android, iOS, Windows, macOS, and Linux.
- [ ] Add core packages via `flutter pub add` (Riverpod, `go_router`, fonts/icons if needed).
- [ ] Set up `lib/core/{theme,routing,utils,widgets}` and feature folder conventions.
- [ ] Implement dark and light `ThemeData` using exact tokens from `docs/PRD.md`.
- [ ] Add placeholder routes for core screens in `go_router`.
- [ ] Verify `dart format`, `flutter analyze`, and `flutter test` pass.

**Acceptance criteria:**
- App compiles and launches cleanly on the current dev platform with the Consistently dark/light theme applied.
- Navigation shell switches cleanly between placeholder screens.
- `dart format`, `flutter analyze`, and `flutter test` pass with zero errors.

---

## Phase 1 — Data layer
**Goal:** Set up the offline-first Drift/SQLite database, tables, repositories, and starter presets.

**Tasks:**
- [ ] Add Drift & SQLite packages via `flutter pub add` and dev dependencies for `build_runner`.
- [ ] Confirm schema details (`id` type, optional `category`, `why_note`, `sort_order` columns) before migrating.
- [ ] Define `habits`, `habit_logs` (unique `(habit_id, date)`), and `settings` tables.
- [ ] Run `build_runner` to generate Drift code.
- [ ] Implement repositories for habits, logs, and settings.
- [ ] Add unit tests using an in-memory database (CRUD, archive preserves logs, unique date constraint).

**Acceptance criteria:**
- All tables create cleanly via Drift migrations with no hand-written generated code.
- Repository CRUD and unique `(habit_id, date)` tests pass.
- No network code exists anywhere in the app.

---

## Phase 2 — Streak engine with tests
**Goal:** Build and thoroughly test the pure-Dart schedule and streak engine.

**Tasks:**
- [ ] Implement schedule matching (`daily`, `weekdays`, `times_per_week`).
- [ ] Implement streak calculation rules:
  - Consecutive scheduled days completed.
  - Unscheduled days never break streaks.
  - `skipped` and `frozen` days neither break nor add to streaks.
  - Max 2 `frozen` days per habit per calendar month.
  - Missed scheduled days stay visibly missed.
- [ ] Compute `currentStreak`, `bestStreak`, `totalCompletions`, and `missedYesterday` ("bounce back" flag).
- [ ] Write comprehensive unit tests covering edge cases (month boundaries, freeze cap, empty history, unscheduled gaps, `times_per_week`).

**Acceptance criteria:**
- Streak engine has zero Flutter/UI imports.
- All unit tests pass covering every rule and edge case.
- Freeze cap enforcement rejects a 3rd freeze in the same calendar month.

---

## Phase 3 — Today screen
**Goal:** Ship the fast, calm primary screen where users log today's habits in under 2 seconds.

**Tasks:**
- [ ] Display only habits scheduled for today.
- [ ] One-tap toggle for `yes_no` habits; inline inputs for `count` and `timed` habits.
- [ ] Header displaying today's completion percentage and best active streak.
- [ ] "Bounce back" banner when yesterday was missed ("never miss twice").
- [ ] Quick actions sheet/menu per habit: skip, freeze (respecting 2/month limit), add/edit note.

**Acceptance criteria:**
- Checking off a `yes_no` habit takes 1 tap and persists across app restarts.
- Header completion % and streak update immediately when logs change.
- Freezes past the monthly cap are blocked with a clear message.
- Widget tests cover check-off, inline count/timed input, and bounce-back banner.

---

## Phase 4 — Habit management
**Goal:** Full habit lifecycle management and starter presets.

**Tasks:**
- [ ] Add/Edit habit screen (name, icon, color, category, type, target value, schedule, optional reminder time, optional "why" note).
- [ ] Starter presets: Code practice, Study, Gym, Read, Sleep on time, AKTU exam prep, 30-day challenge presets.
- [ ] Habit detail screen (history summary, edit, archive, delete with confirmation).
- [ ] Reorder habits UI with persisted order.

**Acceptance criteria:**
- Users can create, edit, reorder, archive, and delete all 3 habit types and 3 schedule types.
- Archiving hides a habit from Today while preserving its full log history.
- Presets populate the Add form accurately.

---

## Phase 5 — Stats & heatmap
**Goal:** Honest visual progress tracking with heatmaps, summaries, and calendar drill-down.

**Tasks:**
- [ ] GitHub-style 90-day heatmap (overall and per habit) using PRD heatmap tokens.
- [ ] Completion rates over 7, 30, and 90 days.
- [ ] Weekly and monthly summaries, plus best and worst weekday.
- [ ] Calendar view with a per-day detail bottom sheet (showing done, skipped, frozen, missed, and notes).

**Acceptance criteria:**
- Missed scheduled days remain visibly distinct from unscheduled days.
- Completion rates match pure-Dart calculation tests.
- Tapping any calendar day opens accurate logs for that date.

---

## Phase 6 — Reminders
**Goal:** Per-habit local notifications with smart quiet behavior and actions.

**Tasks:**
- [ ] Integrate `flutter_local_notifications` and permission handling.
- [ ] Schedule per-habit reminders matching `schedule_type` and `reminder_time`.
- [ ] Add notification actions: **Done**, **Snooze**, **Skip**.
- [ ] Cancel/suppress reminder if the habit is already completed for the day.
- [ ] Document/verify desktop behavior on Windows, macOS, and Linux (mark untested platforms `UNVERIFIED`).

**Acceptance criteria:**
- Notifications fire at scheduled times on verified platforms.
- Completing a habit suppresses that day's reminder.
- Action buttons update `habit_logs` properly.

---

## Phase 7 — Export/Import & settings
**Goal:** Full data ownership, customization, and accessibility polish.

**Tasks:**
- [ ] Export all data to CSV and JSON.
- [ ] Import CSV/JSON with validation and conflict handling.
- [ ] Delete-all-data option with explicit confirmation dialog.
- [ ] Settings UI: light/dark/system theme, accent color, week start day, color-blind-safe heatmap option.
- [ ] Accessibility pass: large text scaling and screen-reader semantics/labels.

**Acceptance criteria:**
- Exporting then re-importing JSON restores habits and logs accurately.
- Invalid import files fail gracefully without corrupting existing data.
- Theme, accent, week start day, and color-blind heatmap persist across restarts.

---

## Phase 8 — Onboarding & Hindi
**Goal:** Smooth first-run experience and English/Hindi localization.

**Tasks:**
- [ ] Build short onboarding flow with preset habit selection (skippable).
- [ ] Add Flutter localization (`l10n`) for English and Hindi across all MVP screens.
- [ ] Persist selected locale in `settings`.

**Acceptance criteria:**
- First launch guides users into Today with selected presets in under 30 seconds.
- Switching between English and Hindi updates all strings cleanly with no overflow.

---

## Phase 9 — Desktop tray & mobile widgets
**Goal:** Quick-log everywhere without opening the full app.

**Tasks:**
- [ ] Android and iOS home-screen widgets showing today's habits.
- [ ] Desktop menu-bar / system-tray quick-log on Windows, macOS, and Linux.
- [ ] Global keyboard shortcut for quick add on desktop.
- [ ] Add GitHub Actions workflows for Windows and Linux builds.

**Acceptance criteria:**
- Widgets and tray reflect live completion state and allow quick logging (platforms not available locally marked `UNVERIFIED`).
- CI workflows build Windows and Linux artifacts cleanly.

---

## Phase 10 — Sync & accounts
**Goal:** Optional Supabase authentication and multi-device sync while staying local-first.

**Tasks:**
- [ ] Add optional account sign-in/sign-up via Supabase.
- [ ] Design conflict-resolution rules (local-first, last-write-wins or explicit timestamps).
- [ ] Sync `habits`, `habit_logs`, and `settings` securely with RLS.

**Acceptance criteria:**
- Users can still use the entire app without creating an account.
- Signed-in users sync cleanly across devices with no cross-user data exposure.

---

## Phase 11 — Challenges
**Goal:** Social consistency sprints with privacy-safe sharing.

**Tasks:**
- [ ] 7, 14, and 30-day sprint templates (coding, study, fitness).
- [ ] Shareable heatmap-only progress card (hides private habit names).
- [ ] Optional small accountability groups (2–5 people).

**Acceptance criteria:**
- Shareable card exports cleanly without leaking private habit details.
- Sprint progress tracks accurately against challenge dates.

---

## Phase 12 — AI features (opt-in)
**Goal:** Helpful, privacy-respecting AI tools powered by our own backend.

**Tasks:**
- [ ] Build small Node.js backend proxy (no AI keys in the Flutter app).
- [ ] Natural-language habit creation (e.g., `"gym Mon/Wed/Fri at 6am"`).
- [ ] Weekly review: what worked, what slipped, one small suggestion.
- [ ] Tiny-habit mode (shrinks a habit when struggling).
- [ ] Mood and energy check-ins linked to habits.

**Acceptance criteria:**
- All AI features are strictly opt-in and off by default.
- Zero provider API keys exist inside client code.
- App remains fully functional when offline or with AI disabled.

---

## Phase 13 — Focus Sessions (Pomodoro linked to habits)
**Goal:** Wall-clock Pomodoro focus sessions optionally linked to timed habits, with automatic minute crediting and stats summary.

**Tasks:**
- [x] Add `focus_sessions` table (Drift `schemaVersion = 2`), migration from v1, and `FocusRepository`.
- [x] Implement pure-Dart `FocusSessionStateMachine` (`25/5`, `50/10`, custom `5–180` min, wall-clock remaining, overdue restore, distraction count, midnight `localDate`).
- [x] Credit `round(actual/60)` minutes (`>= 60s`) to linked timed habit inside a transaction and mark `done` at target.
- [x] Add Focus screen (opened from Today AppBar) and Stats summary card.
- [x] Bump backup export/import to `schemaVersion = 2` (backwards-compatible with v1) and wipe `focus_sessions` in `deleteAllData()`.
- [x] Localize Focus strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add state machine, repository, migration v1→v2, and backup tests.

**Acceptance criteria:**
- All Phase 13 unit, repository, migration, and backup tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 14 — Goals with deadline countdown
**Goal:** Deadline-driven goals linked to habits with factual countdown and 30-day consistency from the Phase 2 engine.

**Tasks:**
- [x] Add `goals` and `goal_habits` tables (Drift `schemaVersion = 3`, partial unique index on non-deleted links, v2→v3 migration).
- [x] Implement pure-Dart `GoalProgressCalculator` and `GoalValidator`.
- [x] Build Goals screen, Add/Edit modal, Goal detail screen, and compact Today nearest-deadline card.
- [x] Bump backup export/import to `schemaVersion = 3` (imports v1, v2, v3) and wipe new tables in `deleteAllData()`.
- [x] Localize Goals strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add unit, widget, migration v2→v3, and backup tests.

**Acceptance criteria:**
- All Phase 14 unit, widget, migration, and backup tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 15 — Hard Day mode (anti-guilt)
**Goal:** Opt-in reduced targets for rough days (max 4/month) while keeping streaks and history completely honest.

**Tasks:**
- [x] Add `habits.tiny_target`, `habit_logs.tiny`, and `hard_days` table (Drift `schemaVersion = 4`, v3→v4 migration).
- [x] Implement pure-Dart `HardDayPolicy` (effective target, monthly cap, tiny flagging) without altering `StreakEngine`.
- [x] Add Hard Day toggle + first-time intro sheet on Today header, optional tiny target field on habit form, `"Done (hard day)"` labels in heatmap/calendar, and `"Hard-day completions"` stat.
- [x] Bump backup export/import to `schemaVersion = 4` (imports v1–v4) and wipe `hard_days` in `deleteAllData()`.
- [x] Localize Hard Day strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add policy, unchanged-engine proof, repository, heatmap label, migration v3→v4, and backup tests.

**Acceptance criteria:**
- All Phase 15 tests pass; `StreakEngine` unchanged.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 16 — Milestones and self-set rewards
**Goal:** Lazy streak milestones (7, 21, 30, 66, 100 days) with once-only calm celebration and editable self-set rewards.

**Tasks:**
- [x] Add `habit_milestones` table (Drift `schemaVersion = 5`, v4→v5 migration, partial unique index).
- [x] Implement pure-Dart `MilestoneEngine` (jump detection, once-only, today/yesterday celebration window, reward validation).
- [x] Add `HabitMilestonesSection` on Habit Detail and calm `MilestoneCelebrationSheet` respecting reduce-motion.
- [x] Bump backup export/import to `schemaVersion = 5` (imports v1–v5, silent on import) and wipe `habit_milestones` in `deleteAllData()`.
- [x] Localize Milestones strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add engine, repository, migration v4→v5, and backup tests.

**Acceptance criteria:**
- All Phase 16 tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 17 — Daily Top 3 and evening check-in
**Goal:** Lightweight daily Top 3 priorities and a 30-second evening check-in with factual blocker insights.

**Tasks:**
- [x] Add `daily_priorities` and `evening_checkins` tables (Drift `schemaVersion = 6`, v5→v6 migration).
- [x] Implement pure-Dart `CheckinInsightsCalculator` (7-day priority rate, 30-day top blocker with `>= 7` minimum-data threshold, post-18:00 prompt rule).
- [x] Build collapsible `DailyTop3Card`, `EveningCheckinPromptCard`, and `EveningCheckinScreen`.
- [x] Bump backup export/import to `schemaVersion = 6` (imports v1–v6) and wipe new tables in `deleteAllData()`.
- [x] Localize Phase 17 strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add insights, repository, widget, migration v5→v6, and backup tests.

**Acceptance criteria:**
- All Phase 17 tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 18 — Exam Mode
**Goal:** Pause non-study habits during exam windows without breaking streaks or skewing completion rates.

**Tasks:**
- [x] Write and approve `docs/EXAM_MODE_DESIGN.md`.
- [x] Add optional `pausedDates` to `StreakEngine.compute` and `computeOverallHeatmap`; add `DayOutcome.paused` (all existing engine tests pass unchanged).
- [x] Add `exam_modes` and `habit_pauses` tables (Drift `schemaVersion = 7`, v6→v7 migration).
- [x] Implement `ExamModeScreen`, `ExamModeBanner`, collapsed `"Paused for exams"` section on Today, and 3 generic exam presets.
- [x] Bump backup export/import to `schemaVersion = 7` (imports v1–v7) and wipe new tables in `deleteAllData()`.
- [x] Localize Exam Mode strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add engine, repository, widget, migration v6→v7, and backup tests.

**Acceptance criteria:**
- All Phase 18 tests and all unchanged existing engine tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 19 — Cue ("when and where") and "why" prompts
**Goal:** Help students anchor habits to a concrete cue and gently recall their "why" before skipping.

**Tasks:**
- [x] Add `habits.cue_text` (Drift `schemaVersion = 8`, v7→v8 migration).
- [x] Add cue field to habit form and show cue subtitle on habit card and Habit Detail.
- [x] Add once-per-day skip "why" sheet (`"I'll do it"` / `"Skip anyway"`); leave freeze flow and notification text unchanged.
- [x] Bump backup export/import to `schemaVersion = 8` (imports v1–v8).
- [x] Note global bounce-back banner in `docs/IDEAS.md`.
- [x] Localize Phase 19 strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add widget, migration v7→v8, and backup tests.

**Acceptance criteria:**
- All Phase 19 tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 20 — Energy and mood check-in
**Goal:** Private, on-device mood & energy logging with factual Stats summaries (`>= 14` entries).

**Tasks:**
- [x] Add `mood_logs` table (Drift `schemaVersion = 9`, v8→v9 migration, partial unique index).
- [x] Implement pure-Dart `MoodInsightsCalculator` (`>= 14` entry threshold, avg energy by weekday, `>=80%` vs `<80%` mood buckets).
- [x] Add `"How are you today?"` chip, accessible 5-step sheet (icons + labels + semantics), Calendar day edit row, and Stats insights card.
- [x] Bump backup export/import to `schemaVersion = 9` (imports v1–v9) and update `docs/PRIVACY.md`.
- [x] Localize Phase 20 strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add insights, migration v8→v9, and backup tests.

**Acceptance criteria:**
- All Phase 20 tests pass.
- `dart format --set-exit-if-changed .`, `flutter analyze`, and `flutter test` pass.

---

## Phase 21 — Study buddy pact (design only)
**Goal:** Produce a privacy-first design document for small study accountability pacts before any backend/network work.

**Tasks:**
- [x] Write `docs/BUDDY_DESIGN.md` covering minimum-data sharing, short-lived invite codes, abuse/spam controls, RLS SQL outline, and GDPR/DPDP deletion.
- [ ] Awaiting approval & live Phase 10 sync backend before implementation.

---

## Phase 10B — Optional sign-in (feature-flagged)
**Goal:** Guest-first optional accounts (Email OTP, Google, Apple on iOS) strictly hidden behind `ENABLE_CLOUD_SYNC=false`.

**Tasks:**
- [x] Write and approve `docs/AUTH_DESIGN.md` (Apple Guideline 4.8, per-platform flows, RLS SQL for all 12 synced tables, `mood_logs` excluded).
- [x] Implement pure-Dart `AuthService`, `AuthValidator`, `PlatformAuthCapability`, and feature-flagged `AccountSyncSection` in Settings.
- [x] Update `docs/PRIVACY.md` and create draft `docs/TERMS.md`.
- [x] Localize Phase 10B strings in EN/HI ARBs (Hindi marked `UNVERIFIED`).
- [x] Add unit and widget tests using `FakeAuthClient`.
- [ ] Live Supabase/Google/Apple SDK wiring pending console keys and device QA (`UNVERIFIED`).
