import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/database_providers.dart';
import '../../habits/data/log_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../domain/reminder_planner.dart';

/// Action IDs attached to habit reminder notifications.
abstract final class ReminderActionIds {
  static const String done = 'done';
  static const String snooze15 = 'snooze_15';
  static const String skip = 'skip';
  static const String category = 'habit_reminder';
}

/// Thin wrapper over `flutter_local_notifications` v22.3.3.
///
/// Linux does not support system-wide scheduling, so scheduling safely no-ops
/// on unsupported platforms.
class LocalNotificationService {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    required LogRepository logRepository,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _logRepository = logRepository;

  final FlutterLocalNotificationsPlugin _plugin;
  final LogRepository _logRepository;
  bool _initialized = false;

  bool get supportsScheduling =>
      !kIsWeb && defaultTargetPlatform != TargetPlatform.linux;

  Future<void> initialize() async {
    if (_initialized || !supportsScheduling) return;

    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          ReminderActionIds.category,
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(ReminderActionIds.done, 'Done'),
            DarwinNotificationAction.plain(
              ReminderActionIds.snooze15,
              'Snooze 15 min',
            ),
            DarwinNotificationAction.plain(ReminderActionIds.skip, 'Skip'),
          ],
        ),
      ],
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'Consistently',
      appUserModelId: 'app.consistently.consistently',
      guid: '8f8a4d2c-7b65-4e92-a3e1-1b7c9d4e5f6a',
    );

    final settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      windows: windowsSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );
    _initialized = true;
  }

  /// Requests OS notification permission (call after showing a friendly explainer).
  Future<bool> requestPermissions() async {
    if (!supportsScheduling) return false;
    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return (await android?.requestNotificationsPermission()) ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return (await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      return (await macos?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    return true;
  }

  Future<void> applyPlan(ReminderPlan plan) async {
    if (!supportsScheduling) return;
    await initialize();

    for (final id in plan.toCancelIds) {
      await _plugin.cancel(id: id);
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'habit_reminders',
        'Habit reminders',
        channelDescription: 'Daily reminders for scheduled habits.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(ReminderActionIds.done, 'Done'),
          AndroidNotificationAction(
            ReminderActionIds.snooze15,
            'Snooze 15 min',
          ),
          AndroidNotificationAction(ReminderActionIds.skip, 'Skip'),
        ],
      ),
      iOS: DarwinNotificationDetails(
        categoryIdentifier: ReminderActionIds.category,
      ),
      macOS: DarwinNotificationDetails(
        categoryIdentifier: ReminderActionIds.category,
      ),
    );

    for (final item in plan.toSchedule) {
      final date = LocalDate.parse(item.date);
      final scheduled = tz.TZDateTime(
        tz.local,
        date.year,
        date.month,
        date.day,
        item.hour,
        item.minute,
      );
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) continue;

      await _plugin.zonedSchedule(
        id: item.id,
        title: item.habitName,
        body: 'Time to check in on Consistently.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: item.payload,
      );
    }
  }

  Future<void> _onNotificationResponse(NotificationResponse response) async {
    final payload = response.payload;
    if (payload == null) return;
    final parts = payload.split('|');
    if (parts.length != 2) return;

    final habitId = parts[0];
    final date = parts[1];

    switch (response.actionId) {
      case ReminderActionIds.done:
        await _logRepository.setLog(
          habitId: habitId,
          date: date,
          status: HabitLogStatus.done,
          value: 1,
        );
      case ReminderActionIds.skip:
        await _logRepository.setLog(
          habitId: habitId,
          date: date,
          status: HabitLogStatus.skipped,
        );
      case ReminderActionIds.snooze15:
        if (!supportsScheduling) return;
        final snoozeTime = tz.TZDateTime.now(
          tz.local,
        ).add(const Duration(minutes: 15));
        await _plugin.zonedSchedule(
          id: ReminderPlanner.notificationIdFor(habitId, date),
          title: 'Habit reminder (snoozed)',
          body: 'Ready to check in now?',
          scheduledDate: snoozeTime,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders',
              'Habit reminders',
            ),
            iOS: DarwinNotificationDetails(
              categoryIdentifier: ReminderActionIds.category,
            ),
            macOS: DarwinNotificationDetails(
              categoryIdentifier: ReminderActionIds.category,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      default:
        break;
    }
  }
}

final Provider<LocalNotificationService> localNotificationServiceProvider =
    Provider<LocalNotificationService>(
      (Ref ref) => LocalNotificationService(
        logRepository: ref.watch(logRepositoryProvider),
      ),
    );
