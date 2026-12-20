# Mobile Home-Screen Widgets (Phase 9B)

Package added via `flutter pub add home_widget` (`0.11.0`).

## Data & Interactivity Contract

- **Shared payload key:** `today_habits_json`
- **Serialized format:** `WidgetPayload.toJsonString()` (pure Dart, unit-tested in `app/test/features/quicklog/domain/widget_payload_test.dart`)
  ```json
  {
    "date": "2026-12-20",
    "completedCount": 1,
    "totalCount": 3,
    "habits": [
      { "id": "uuid", "name": "Code practice", "done": true }
    ]
  }
  ```
- **Check-off URI:** `consistently://checkoff?habitId=<id>&date=<YYYY-MM-DD>`
  - Handled by `HomeWidget.registerInteractivityCallback(...)` which writes `HabitLogStatus.done` to Drift via `LogRepository`.

---

## Android Setup (Kotlin `AppWidgetProvider`) — `UNVERIFIED`

1. Create `android/app/src/main/res/xml/consistently_widget_info.xml` defining widget dimensions and `updatePeriodMillis`.
2. Create `android/app/src/main/res/layout/consistently_widget.xml` with completion header and habit check-off rows.
3. Implement `ConsistentlyWidgetProvider.kt` extending `HomeWidgetProvider` (from `es.antonborri.home_widget.HomeWidgetProvider`):
   - Reads `widgetData.getString("today_habits_json", "{}")`.
   - Binds each habit row's click `PendingIntent` via `HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("consistently://checkoff?habitId=$id&date=$date"))`.
4. Register `ConsistentlyWidgetProvider` and `HomeWidgetBackgroundReceiver` in `android/app/src/main/AndroidManifest.xml`.
5. Test on a physical Android device (check Java/Gradle compatibility noted in Phase 0).

---

## iOS WidgetKit Setup — `UNVERIFIED`

Requires **Xcode** and an **Apple Developer account** with App Groups configured:

1. Open `app/ios/Runner.xcworkspace` in Xcode.
2. Add a **Widget Extension** target named `ConsistentlyWidget`.
3. Enable the **App Groups** capability on both `Runner` and `ConsistentlyWidget` using the same group ID (e.g., `group.app.consistently`).
4. In Dart, call `HomeWidget.setAppGroupId('group.app.consistently')` before reading/writing widget data.
5. Read `today_habits_json` from `UserDefaults(suiteName: "group.app.consistently")` in the Swift `TimelineProvider`.
6. Use SwiftUI `Button(intent:)` (iOS 17+) to fire `consistently://checkoff?habitId=...&date=...` back to the app.

---

## Verification Status

| Platform | Status | Notes |
|----------|--------|-------|
| **Dart payload & URI parser** | `PASS` | Unit-tested in `widget_payload_test.dart`. |
| **Android native widget** | `UNVERIFIED` | Native Kotlin layout/provider files not yet compiled or tested on a device. |
| **iOS WidgetKit extension** | `UNVERIFIED` | Requires Xcode extension target and Apple Developer App Group provisioning. |
