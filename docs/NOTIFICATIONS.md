# Local Notifications — Platform Support & Verification

Verified against `flutter_local_notifications` documentation on `pub.dev` before Phase 6 implementation.

## Platform Support Matrix

| Platform | Scheduling (`zonedSchedule`) | Action Buttons (Done / Snooze / Skip) | Permission Prompt | Notes |
|----------|-----------------------------|---------------------------------------|-------------------|-------|
| **Android** | Supported (exact/inexact alarms + `timezone`) | Supported | Required on Android 13+ (`POST_NOTIFICATIONS`) | Boot receiver needed to persist alarms across reboots. |
| **iOS** | Supported (`UNUserNotificationCenter`) | Supported via Darwin notification categories | Required | OS limit: **64 most recent pending notifications** max. |
| **macOS** | Supported (`UNUserNotificationCenter`) | Supported via Darwin notification categories | Required | Mirrors iOS capabilities; legacy deprecated scheduling APIs omitted. |
| **Windows** | Partially supported via FFI (`UNVERIFIED` in this environment) | Depends on native shell (`UNVERIFIED`) | OS-level toast settings | Some repeating intervals throw `UnsupportedError`; our 7-day individual schedule avoids repeating intervals. |
| **Linux** | **Not supported** | Depends on desktop notification daemon (`UNVERIFIED`) | None | Linux lacks a system-wide scheduling API; `zonedSchedule` does not function on Linux. |

## Design Implemented in Phase 6

1. **7-day individual schedule planner (`ReminderPlanner`, pure Dart):**
   - Plans individual one-shot notifications for the next 7 calendar days (`today..today+6`) for each active, non-archived habit that has a valid `reminderTime` (`"HH:mm"`).
   - Skips days where the habit is not scheduled (reuses `StreakEngine.isScheduled`).
   - Cancels / omits days where the habit already has a log (`done`, `skipped`, or `frozen`).
   - Skips timestamps that have already passed relative to `nowMinutes`.
   - Generates **deterministic integer notification IDs** from `habitId + date` (stable FNV-1a 32-bit hash clamped to positive signed 31-bit int).
2. **Permission flow:**
   - Friendly explanation dialog helper before calling OS permission request (Android 13+ / iOS / macOS).
   - Denial handled gracefully with a message pointing users to system settings.
3. **Notification actions:**
   - Action IDs defined: `done`, `snooze_15`, `skip`.
   - Handlers delegate cleanly to `LogRepository` (`setLog`) and rescheduler (`ReminderCoordinator`).

## Manual Test Checklist

- [ ] **Android 13+:** Verify friendly explanation appears before OS `POST_NOTIFICATIONS` prompt. (`UNVERIFIED`)
- [ ] **Android:** Schedule a habit 2 minutes ahead, confirm notification fires with **Done**, **Snooze 15 min**, **Skip** buttons. (`UNVERIFIED`)
- [ ] **Android:** Mark habit done before reminder time and confirm today's notification is cancelled. (`UNVERIFIED`)
- [ ] **Android:** Tap **Done** / **Skip** from notification shade and confirm Drift DB updates. (`UNVERIFIED`)
- [ ] **Android:** Tap **Snooze 15 min** and confirm rescheduled toast fires ~15 minutes later. (`UNVERIFIED`)
- [ ] **iOS:** Verify permission prompt, 64-notification ceiling respect, and Darwin action categories. (`UNVERIFIED`)
- [ ] **macOS:** Run `cd app && flutter run -d macos`, grant notification permission, and verify scheduled reminder + action buttons. (`UNVERIFIED`)
- [ ] **Windows:** Verify toast scheduling on a Windows device. (`UNVERIFIED`)
- [ ] **Android:** Check battery optimization exemption note if OEM kills background alarms. (`UNVERIFIED`)
- [ ] **Android:** Reboot device with a scheduled reminder and confirm `ScheduledNotificationBootReceiver` restores it. (`UNVERIFIED`)
- [ ] **iOS:** Verify 64-notification cap holds when 15+ daily habits have reminders. (`UNVERIFIED` on device; unit-tested in `reminder_planner_test.dart`)
- [ ] **Linux:** Confirm planner safely no-ops without crashing. (`UNVERIFIED`)

## Focus Sessions (Phase 13)

- End-of-session notifications reuse the existing `flutter_local_notifications` plugin setup.
- `ReminderPlanner` behavior (7-day habit reminders, 64-slot iOS cap, deterministic FNV-1a IDs) is **unchanged**.
- On platforms where scheduled notifications are unsupported (Linux, Web), Focus Sessions rely on the in-app wall-clock finish screen and overdue auto-completion on launch (`finalizeOverdueRunningSession`).
