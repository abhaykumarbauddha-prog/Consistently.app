# Product Requirements Document (PRD) — Consistently

## 1. Overview

- **Name:** Consistently
- **Tagline:** Fix your routine, one day at a time.
- **Summary:** A minimal, offline-first habit tracker for students and young professionals. Focuses on honest streaks, clear heatmaps, and fast logging, with optional opt-in AI help in a later phase.
- **Platforms:** Android, iOS, Windows, macOS, Linux (single Flutter codebase).
- **Built by:** A student developer, in public.
- **Target users:** College students (especially AKTU), self-learners and coders, and gym/fitness beginners.

### Design principles
1. **Fast:** Logging a habit takes under 2 seconds.
2. **Honest:** Missed days stay visible, so streaks mean something.
3. **Forgiving:** Skip days, freeze days, and a "never miss twice" nudge instead of guilt.
4. **Private:** Local-first, with no account needed to use it.
5. **Calm:** Clean, modern, uncluttered UI in light and dark mode.

---

## 2. Core features

### A. Habits
- **Types:**
  - `yes_no` — did you do it?
  - `count` — numeric target (e.g., 8 glasses, 20 pushups).
  - `timed` — duration target (e.g., 60 min coding).
- **Schedules:**
  - Daily.
  - Specific weekdays.
  - X times per week.
- **Fields & customization:** Name, icon, color, category, optional reminder time, optional note ("why this matters").
- **Management actions:** Create, edit, archive (history kept), delete, reorder.
- **Starter presets:** Code practice, Study, Gym, Read, Sleep on time, AKTU exam prep, and 30-day challenge presets.

### B. Today screen
- Shows only habits scheduled for today, with one-tap check-off.
- Inline inputs for `count` and `timed` habits.
- Header shows today's completion percentage and best active streak.
- "Bounce back" banner when yesterday was missed ("never miss twice").
- Quick actions: skip, freeze, add a note.

### C. Streaks & honesty rules
- Streak = consecutive **scheduled** days completed. Unscheduled days never break a streak.
- `skipped` and `frozen` days neither break nor add to the streak.
- Maximum **2 freezes per habit per calendar month**.
- Missed days always stay visibly missed in history and the heatmap.
- Track: **current streak**, **best streak**, and **total completions**.

### D. Stats & heatmap
- GitHub-style 90-day heatmap per habit and overall.
- Completion rate over 7, 30, and 90 days.
- Weekly and monthly summaries, plus best and worst weekday.
- Calendar view with a per-day detail sheet.

### E. Reminders
- Per-habit local notifications.
- Action buttons on notifications: **Done**, **Snooze**, **Skip**.
- Smart quiet behavior: do not send a reminder if the habit is already completed today.
- Desktop notification support on Windows, macOS, and Linux.

### F. Quick-log everywhere
- Android and iOS home-screen widgets.
- Desktop menu-bar / system-tray quick-log.
- Global keyboard shortcut for quick add on desktop.

### G. Challenges (later — Phase 11)
- 7, 14, and 30-day sprints (coding, study, fitness).
- Shareable progress card (heatmap only; no private habit list shown).
- Optional small accountability groups (2–5 people).

### H. AI features (opt-in, later — Phase 12)
- Natural-language habit creation (e.g., `"gym Mon/Wed/Fri at 6am"`).
- Weekly review: what worked, what slipped, and one small suggestion.
- Tiny-habit mode: shrinks a habit when you are struggling.
- Mood and energy check-ins linked to habits.
- Runs exclusively through our own Node.js backend (no API keys in the app) and is strictly opt-in.

### I. Data & privacy
- Fully offline by default (Drift / SQLite).
- No network code in the MVP.
- Export and import in **CSV** and **JSON** formats.
- Delete-all-data option with confirmation.
- Optional account and cloud sync later via Supabase (Phase 10).

### J. Settings & polish
- Light, dark, and system theme modes.
- Accent color options.
- Week start day preference.
- Languages: **English** and **Hindi**.
- Accessibility: large text scaling, screen-reader semantics/labels, color-blind-safe heatmap palette option.

---

## 3. Main screens

1. Onboarding
2. Today
3. Habit detail
4. Add / Edit habit
5. Stats & heatmap
6. Calendar
7. Challenges
8. Settings
9. Export / Import

---

## 4. Pricing (product context)

- **Starter (free):** Up to 5 habits, heatmap and streaks, starter template, public challenges.
- **Founder deal:** Unlimited habits, all student packs, founder's badge, and beta group (exact price TBD).
- **Pro (later):** Cloud sync, AI review, widgets, extra themes, integrations.

---

## 5. Brand & design tokens

Matches the live landing page (`consistentlyapp.vercel.app`, defined in [styles.css](../styles.css)):

### Colors (dark default)
| Token | Value | Usage |
|-------|-------|-------|
| `bg` | `#0A0C0F` | App background |
| `bgAlt` | `#0F1217` | Alternate section / secondary surface |
| `surface` | `#141820` | Cards, sheets, inputs |
| `surfaceHover` | `#1A202B` | Interactive hover / pressed surface |
| `border` | `rgba(255, 255, 255, 0.08)` | Subtle hairline borders |
| `borderStrong` | `rgba(255, 255, 255, 0.14)` | Card / input borders |
| `text` | `#F3F5F8` | Primary text |
| `textMuted` | `#9AA4B2` | Secondary text |
| `textDim` | `#6F7A8A` | Labels / hints |
| `accent` | `#34D399` | Primary emerald accent |
| `accentStrong` | `#10B981` | Strong accent state |
| `accentSoft` | `rgba(52, 211, 153, 0.14)` | Tinted chip / pill fill |
| `accentBorder` | `rgba(52, 211, 153, 0.32)` | Highlighted card / chip border |

### Heatmap levels
| Level | Color |
|-------|-------|
| `l0` (none / missed) | `#1B212C` |
| `l1` | `#0E3B2E` |
| `l2` | `#116149` |
| `l3` | `#10926C` |
| `l4` (100% done) | `#34D399` |

*(Light mode and color-blind-safe heatmap variants are designed in Phase 0 and Phase 7.)*

### Typography & radius
- **Sans font:** `Inter` (system fallback: `-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif`)
- **Mono font:** `JetBrains Mono` (used for streak counts, percentages, badges, and dates)
- **Radius:** `14px` (cards), `10px` (buttons / inputs / habit rows), `4px` (heatmap cells)

## 8. Focus Sessions (Phase 13)
- Pomodoro-style timer opened from the Today AppBar (not a new bottom tab).
- Optional link to **timed** habits only (or "Free focus").
- Presets: **25/5** and **50/10** minutes, plus custom **5–180** minutes. Breaks are UI-only countdowns and are never stored.
- Wall-clock remaining time (`startedAtUtc + plannedSeconds - clock()`), no pause (stop early only), distraction counter.
- Only one running session at a time; overdue running sessions auto-complete on launch.
- Sessions `>= 60` seconds credit `round(actual/60)` minutes to the linked timed habit's `local_date` (the day it started, even across midnight) and mark `done` if `value >= target`.
- Stats screen shows today's focus minutes, last 7 days total, and session count.

## 9. Goals with Deadline Countdown (Phase 14)
- Goals with title (`1–60` chars), optional notes, target date (`"YYYY-MM-DD"`, past dates rejected on creation), archive, and completion toggle.
- Many-to-many link to habits (`goal_habits`, unique on non-deleted `(goal_id, habit_id)`).
- Factual progress only (no "on track" / "behind" labels or predictions): `daysLeft`, `elapsedFraction` clamped `0..1`, mean 30-day completion rate from the Phase 2 engine across linked non-archived/non-deleted habits, and each linked habit's current streak.
- Today shows ONE compact card for the active goal with the nearest deadline (hidden if none).

## 10. Hard Day Mode (Phase 15)
- Anti-guilt mode with max **4 hard days per calendar month**.
- Effective target on a hard day: `tiny_target` if set, else `max(1, ceil(target_value / 3))` for count & timed habits (`yes_no` unchanged).
- Reaches reduced target but not full target → `status = done, tiny = true`. Streak engine is **unchanged**.
- Honesty: heatmap tooltip, calendar day sheet, and screen-reader labels explicitly say `"Done (hard day)"`. Stats display `"Hard-day completions"`.

## 11. Milestones & Self-Set Rewards (Phase 16)
- Streak thresholds: **7, 21, 30, 66, and 100 days** (`habit_milestones`, created lazily).
- Each threshold is celebrated at most **once per habit, ever** (even after a streak reset).
- Backfilled edits (older than yesterday) and data imports mark reached thresholds silently.
- Optional self-set reward text (max 80 chars) per threshold on Habit Detail, shown in the calm celebration sheet (built-in Flutter animations only, skipped when reduce-motion is enabled).

## 12. Daily Top 3 & Evening Check-in (Phase 17)
- Collapsible Daily Top 3 card on Today (max 3 priorities/date, quick add, check-off, reorder, soft delete). Separate from habits and streaks; unfinished items do not carry over automatically.
- Evening check-in screen (reachable anytime from Today AppBar, gentle prompt card after 18:00 local time): review today's priorities, optional blocker tag (`tired`, `phone_or_social_media`, `low_motivation`, `too_much_work`, `unexpected_event`, `other`), optional one-line note (max 200 chars).
- Pure-Dart insights: 7-day priorities completion rate; most common 30-day blocker only when `>= 7` check-ins have a blocker (`"X on n of m check-ins"`). No causal wording or advice.

## 13. Exam Mode (Phase 18)
- Temporarily pauses non-kept habits during exams (`exam_modes`, `habit_pauses`; only one active at a time).
- `StreakEngine` accepts optional `pausedDates` (default empty). Paused days without a `done` log preserve streaks, do not trigger `bounceBack`, are excluded from completion-rate denominators, and show `DayOutcome.paused` (`"Paused"`).
- Today shows a countdown banner (`"N days to <name>"`) and a collapsed `"Paused for exams"` section. Logging a paused habit still counts as a normal `done` log.
- Generic exam presets only: `"Revise syllabus"`, `"Solve previous-year papers"`, `"Mock test"`.

## 14. Cue ("when and where") & Why Prompts (Phase 19)
- Optional `cue_text` (max 80 chars, e.g. `"After dinner, at my desk"`) shown as a subtitle on habit cards and Habit Detail.
- Skip flow: when skipping a habit that has a `why_note`, show a sheet with their why and `"I'll do it"` / `"Skip anyway"` at most once per habit per day. Freeze flow and notification text unchanged.

## 15. Energy & Mood Check-in (Phase 20)
- Private, on-device-only `mood_logs` (mood `1–5`, energy `1–5`, unique per active date). Included in JSON exports with visible notice; removed by Delete all data; never sent to servers or AI.
- `"How are you today?"` chip on Today (today only) and editable row in Calendar day detail sheet. Icons + text labels + semantics.
- Pure-Dart insights card on Stats (requires `>= 14` entries): average energy by weekday, and average mood on `>=80%` vs `<80%` habit completion days with day counts (no causal wording).
