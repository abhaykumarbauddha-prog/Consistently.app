import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/domain/streak_models.dart';

/// Pure-Dart input representing a habit for reminder planning.
class ReminderHabitInput {
  const ReminderHabitInput({
    required this.id,
    required this.name,
    required this.scheduleType,
    this.scheduleDays = const <int>[],
    this.timesPerWeek,
    required this.createdDate,
    this.reminderTime,
    this.archived = false,
  });

  final String id;
  final String name;
  final ScheduleType scheduleType;
  final List<int> scheduleDays;
  final int? timesPerWeek;
  final String createdDate;

  /// Local time formatted as `"HH:mm"`, or null if reminders are off.
  final String? reminderTime;
  final bool archived;
}

/// Pure-Dart snapshot of a log entry used to suppress completed reminders.
class ReminderLogRef {
  const ReminderLogRef({required this.habitId, required this.date});

  final String habitId;
  final String date;
}

/// A single planned local notification for a specific `(habitId, date)`.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.habitId,
    required this.habitName,
    required this.date,
    required this.hour,
    required this.minute,
    required this.payload,
  });

  final int id;
  final String habitId;
  final String habitName;
  final String date;
  final int hour;
  final int minute;
  final String payload;
}

/// Deterministic output of [ReminderPlanner.plan].
class ReminderPlan {
  const ReminderPlan({required this.toSchedule, required this.toCancelIds});

  final List<PlannedNotification> toSchedule;
  final List<int> toCancelIds;
}

/// Pure-Dart 7-day notification planner.
///
/// Individual one-shot notifications are planned for the next 7 days so
/// completed, skipped, frozen, or archived habits are cancelled cleanly.
abstract final class ReminderPlanner {
  static const int defaultHorizonDays = 7;

  /// iOS retains at most 64 pending local notifications (`UNUserNotificationCenter`).
  /// Scheduling the nearest 64 across all habits keeps all platforms safe and
  /// avoids silently dropping near-term reminders.
  static const int maxPendingNotifications = 64;

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  /// Stable positive 31-bit integer ID derived from `habitId + dateKey`.
  ///
  /// Uses FNV-1a 32-bit hashing so IDs remain deterministic across restarts
  /// and platforms (unlike Dart's randomized `String.hashCode`).
  static int notificationIdFor(String habitId, String dateKey) {
    final input = '$habitId|$dateKey';
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    final positive = hash & 0x7fffffff;
    return positive == 0 ? 1 : positive;
  }

  /// Parses `"HH:mm"` strictly; returns `null` if invalid.
  static ({int hour, int minute})? parseTime(String? raw) {
    if (raw == null) return null;
    final match = _timePattern.firstMatch(raw.trim());
    if (match == null) return null;
    return (
      hour: int.parse(match.group(1)!),
      minute: int.parse(match.group(2)!),
    );
  }

  static ReminderPlan plan({
    required Iterable<ReminderHabitInput> habits,
    required Iterable<ReminderLogRef> existingLogs,
    required String today,
    required int nowHour,
    required int nowMinute,
    int horizonDays = defaultHorizonDays,
    int maxScheduled = maxPendingNotifications,
  }) {
    final loggedKeys = <String>{
      for (final log in existingLogs) '${log.habitId}|${log.date}',
    };
    final nowMinutes = nowHour * 60 + nowMinute;

    final toSchedule = <PlannedNotification>[];
    final toCancelIds = <int>[];

    for (final habit in habits) {
      final parsedTime = parseTime(habit.reminderTime);
      final scheduleInput = HabitScheduleInput(
        id: habit.id,
        scheduleType: habit.scheduleType,
        scheduleDays: habit.scheduleDays,
        timesPerWeek: habit.timesPerWeek,
        createdDate: habit.createdDate,
      );

      for (var offset = 0; offset < horizonDays; offset++) {
        final date = LocalDate.addDays(today, offset);
        final id = notificationIdFor(habit.id, date);

        final isActiveWithTime = !habit.archived && parsedTime != null;
        final isScheduled = StreakEngine.isScheduled(scheduleInput, date);
        final alreadyLogged = loggedKeys.contains('${habit.id}|$date');
        final isPastToday =
            offset == 0 &&
            parsedTime != null &&
            (parsedTime.hour * 60 + parsedTime.minute) <= nowMinutes;

        if (!isActiveWithTime || !isScheduled || alreadyLogged || isPastToday) {
          toCancelIds.add(id);
          continue;
        }

        toSchedule.add(
          PlannedNotification(
            id: id,
            habitId: habit.id,
            habitName: habit.name,
            date: date,
            hour: parsedTime.hour,
            minute: parsedTime.minute,
            payload: '${habit.id}|$date',
          ),
        );
      }
    }

    // Sort chronologically (nearest upcoming notification first) and enforce
    // the platform cap (64 on iOS) so soonest reminders always win.
    toSchedule.sort((PlannedNotification a, PlannedNotification b) {
      final dateCmp = a.date.compareTo(b.date);
      if (dateCmp != 0) return dateCmp;
      final hourCmp = a.hour.compareTo(b.hour);
      if (hourCmp != 0) return hourCmp;
      final minCmp = a.minute.compareTo(b.minute);
      if (minCmp != 0) return minCmp;
      return a.habitId.compareTo(b.habitId);
    });

    final cappedSchedule = toSchedule.length > maxScheduled
        ? toSchedule.sublist(0, maxScheduled)
        : toSchedule;
    if (toSchedule.length > maxScheduled) {
      for (final overflow in toSchedule.sublist(maxScheduled)) {
        toCancelIds.add(overflow.id);
      }
    }

    return ReminderPlan(
      toSchedule: cappedSchedule,
      toCancelIds: toCancelIds,
    );
  }
}
