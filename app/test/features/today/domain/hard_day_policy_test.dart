import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_engine.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:consistently/features/today/domain/hard_day_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('effectiveTarget handles rounding, min 1, yes_no, and custom tiny', () {
    // yes_no unchanged
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.yesNo,
        targetValue: null,
        tinyTarget: 5,
        isHardDay: true,
      ),
      isNull,
    );

    // Normal day returns full target
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.timed,
        targetValue: 60,
        tinyTarget: 15,
        isHardDay: false,
      ),
      60,
    );

    // Custom tiny target takes precedence on hard day
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.timed,
        targetValue: 60,
        tinyTarget: 15,
        isHardDay: true,
      ),
      15,
    );

    // Default = max(1, ceil(target / 3))
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.count,
        targetValue: 10,
        tinyTarget: null,
        isHardDay: true,
      ),
      4,
    );
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.count,
        targetValue: 1,
        tinyTarget: null,
        isHardDay: true,
      ),
      1,
    );
    expect(
      HardDayPolicy.effectiveTarget(
        type: HabitType.count,
        targetValue: 60,
        tinyTarget: null,
        isHardDay: true,
      ),
      20,
    );
  });

  test('monthly limit allows 4 hard days and disables 5th unless active', () {
    expect(
      HardDayPolicy.canEnableHardDay(
        usedThisMonth: 0,
        alreadyActiveToday: false,
      ),
      isTrue,
    );
    expect(
      HardDayPolicy.canEnableHardDay(
        usedThisMonth: 3,
        alreadyActiveToday: false,
      ),
      isTrue,
    );
    expect(
      HardDayPolicy.canEnableHardDay(
        usedThisMonth: 4,
        alreadyActiveToday: false,
      ),
      isFalse,
    );
    expect(
      HardDayPolicy.canEnableHardDay(
        usedThisMonth: 4,
        alreadyActiveToday: true,
      ),
      isTrue,
    );
  });

  test(
    'evaluateNumericLog flags tiny when meeting hard-day but not full target',
    () {
      // Hard day target for 60 is 20.
      final tinyDone = HardDayPolicy.evaluateNumericLog(
        type: HabitType.timed,
        value: 20,
        targetValue: 60,
        tinyTarget: null,
        isHardDay: true,
      );
      expect(tinyDone.status, HabitLogStatus.done);
      expect(tinyDone.tiny, isTrue);

      final fullDone = HardDayPolicy.evaluateNumericLog(
        type: HabitType.timed,
        value: 60,
        targetValue: 60,
        tinyTarget: null,
        isHardDay: true,
      );
      expect(fullDone.status, HabitLogStatus.done);
      expect(fullDone.tiny, isFalse);

      final belowHard = HardDayPolicy.evaluateNumericLog(
        type: HabitType.timed,
        value: 15,
        targetValue: 60,
        tinyTarget: null,
        isHardDay: true,
      );
      expect(belowHard.status, HabitLogStatus.skipped);
      expect(belowHard.tiny, isFalse);
    },
  );

  test('StreakEngine output is identical for tiny and non-tiny done logs', () {
    const input = HabitScheduleInput(
      id: 'h1',
      scheduleType: ScheduleType.daily,
      createdDate: '2026-12-18',
      targetValue: 60,
    );
    final tinyEval = HardDayPolicy.evaluateNumericLog(
      type: HabitType.timed,
      value: 20,
      targetValue: 60,
      tinyTarget: null,
      isHardDay: true,
    );
    final fullEval = HardDayPolicy.evaluateNumericLog(
      type: HabitType.timed,
      value: 60,
      targetValue: 60,
      tinyTarget: null,
      isHardDay: false,
    );

    final withTiny = StreakEngine.compute(input, <HabitLogEntry>[
      HabitLogEntry(date: '2026-12-18', status: fullEval.status),
      HabitLogEntry(date: '2026-12-19', status: tinyEval.status),
      HabitLogEntry(date: '2026-12-20', status: fullEval.status),
    ], today: '2026-12-20');
    final withFull = StreakEngine.compute(input, <HabitLogEntry>[
      HabitLogEntry(date: '2026-12-18', status: fullEval.status),
      HabitLogEntry(date: '2026-12-19', status: fullEval.status),
      HabitLogEntry(date: '2026-12-20', status: fullEval.status),
    ], today: '2026-12-20');

    expect(withTiny.currentStreak, withFull.currentStreak);
    expect(withTiny.bestStreak, withFull.bestStreak);
    expect(withTiny.totalCompletions, withFull.totalCompletions);
    expect(withTiny.completionRate7, withFull.completionRate7);
    expect(withTiny.completionRate30, withFull.completionRate30);
    expect(withTiny.bounceBack, withFull.bounceBack);
  });
}
