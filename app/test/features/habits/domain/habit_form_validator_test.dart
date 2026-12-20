import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/habits/domain/habit_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HabitFormValidator', () {
    test('validates habit name required and max 40 chars', () {
      expect(HabitFormValidator.validateName(''), isNotNull);
      expect(HabitFormValidator.validateName('   '), isNotNull);
      expect(
        HabitFormValidator.validateName('a' * 41),
        'Name must be 40 characters or fewer.',
      );
      expect(HabitFormValidator.validateName('a' * 40), isNull);
      expect(HabitFormValidator.validateName('Code practice'), isNull);
    });

    test('validates targetValue for count and timed habits only', () {
      expect(
        HabitFormValidator.validateTargetValue(type: HabitType.yesNo, raw: ''),
        isNull,
      );
      expect(
        HabitFormValidator.validateTargetValue(type: HabitType.count, raw: '0'),
        isNotNull,
      );
      expect(
        HabitFormValidator.validateTargetValue(
          type: HabitType.timed,
          raw: 'abc',
        ),
        isNotNull,
      );
      expect(
        HabitFormValidator.validateTargetValue(
          type: HabitType.timed,
          raw: '60',
        ),
        isNull,
      );
    });

    test('validates weekdays selection and times_per_week range', () {
      expect(
        HabitFormValidator.validateScheduleDays(
          scheduleType: ScheduleType.weekdays,
          selectedDays: const <int>[],
        ),
        isNotNull,
      );
      expect(
        HabitFormValidator.validateScheduleDays(
          scheduleType: ScheduleType.weekdays,
          selectedDays: const <int>[1, 3, 5],
        ),
        isNull,
      );
      expect(
        HabitFormValidator.validateTimesPerWeek(
          scheduleType: ScheduleType.timesPerWeek,
          timesPerWeek: 0,
        ),
        isNotNull,
      );
      expect(
        HabitFormValidator.validateTimesPerWeek(
          scheduleType: ScheduleType.timesPerWeek,
          timesPerWeek: 8,
        ),
        isNotNull,
      );
      expect(
        HabitFormValidator.validateTimesPerWeek(
          scheduleType: ScheduleType.timesPerWeek,
          timesPerWeek: 4,
        ),
        isNull,
      );
    });
  });

  group('HabitPreset', () {
    test('includes all 6 required presets', () {
      final names = HabitPreset.defaults.map((HabitPreset p) => p.name).toSet();
      expect(
        names,
        containsAll(<String>[
          'Code practice',
          'Study',
          'Gym',
          'Read',
          'Sleep on time',
          'AKTU exam prep',
        ]),
      );
    });
  });
}
