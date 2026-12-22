import 'habit_enums.dart';

/// Pure-Dart preset definition for quick habit creation.
class HabitPreset {
  const HabitPreset({
    required this.name,
    required this.icon,
    required this.color,
    required this.category,
    required this.type,
    this.targetValue,
    this.scheduleType = ScheduleType.daily,
    this.scheduleDays = const <int>[],
    this.timesPerWeek,
    this.whyNote,
  });

  final String name;
  final String icon;
  final String color;
  final String category;
  final HabitType type;
  final int? targetValue;
  final ScheduleType scheduleType;
  final List<int> scheduleDays;
  final int? timesPerWeek;
  final String? whyNote;

  static const List<HabitPreset> defaults = <HabitPreset>[
    HabitPreset(
      name: 'Code practice',
      icon: 'code',
      color: '#34D399',
      category: 'coding',
      type: HabitType.timed,
      targetValue: 60,
      whyNote: 'Build real projects every day.',
    ),
    HabitPreset(
      name: 'Study',
      icon: 'study',
      color: '#38BDF8',
      category: 'college',
      type: HabitType.count,
      targetValue: 2,
      whyNote: 'Focused study blocks beat last-minute cramming.',
    ),
    HabitPreset(
      name: 'Gym',
      icon: 'gym',
      color: '#FB923C',
      category: 'fitness',
      type: HabitType.yesNo,
      scheduleType: ScheduleType.weekdays,
      scheduleDays: <int>[1, 3, 5],
      whyNote: 'Consistency builds strength.',
    ),
    HabitPreset(
      name: 'Read',
      icon: 'read',
      color: '#818CF8',
      category: 'learning',
      type: HabitType.timed,
      targetValue: 20,
      whyNote: 'Learn something useful daily.',
    ),
    HabitPreset(
      name: 'Sleep on time',
      icon: 'sleep',
      color: '#A78BFA',
      category: 'health',
      type: HabitType.yesNo,
      whyNote: 'Good energy starts the night before.',
    ),
    HabitPreset(
      name: 'AKTU exam prep',
      icon: 'exam',
      color: '#FACC15',
      category: 'college',
      type: HabitType.timed,
      targetValue: 90,
      scheduleType: ScheduleType.weekdays,
      scheduleDays: <int>[1, 2, 3, 4, 5, 6],
      whyNote: 'Cover units & PYQs steadily.',
    ),
    HabitPreset(
      name: 'Revise syllabus',
      icon: 'study',
      color: '#38BDF8',
      category: 'study',
      type: HabitType.timed,
      targetValue: 60,
      whyNote: 'Focused review of key concepts.',
    ),
    HabitPreset(
      name: 'Solve previous-year papers',
      icon: 'exam',
      color: '#FACC15',
      category: 'study',
      type: HabitType.timed,
      targetValue: 90,
      whyNote: 'Practice real exam structure and pacing.',
    ),
    HabitPreset(
      name: 'Mock test',
      icon: 'exam',
      color: '#FB923C',
      category: 'study',
      type: HabitType.count,
      targetValue: 1,
      whyNote: 'Simulate exam conditions honestly.',
    ),
  ];
}

/// Pure-Dart validator for the Add/Edit habit form.
abstract final class HabitFormValidator {
  static const int maxNameLength = 40;

  static String? validateName(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Habit name is required.';
    }
    if (trimmed.length > maxNameLength) {
      return 'Name must be $maxNameLength characters or fewer.';
    }
    return null;
  }

  static String? validateTargetValue({
    required HabitType type,
    required String? raw,
  }) {
    if (type == HabitType.yesNo) return null;
    final parsed = int.tryParse((raw ?? '').trim());
    if (parsed == null || parsed <= 0) {
      return type == HabitType.timed
          ? 'Enter a target duration in minutes (1 or more).'
          : 'Enter a target count (1 or more).';
    }
    return null;
  }

  static String? validateScheduleDays({
    required ScheduleType scheduleType,
    required List<int> selectedDays,
  }) {
    if (scheduleType == ScheduleType.weekdays && selectedDays.isEmpty) {
      return 'Select at least one weekday.';
    }
    return null;
  }

  static String? validateTimesPerWeek({
    required ScheduleType scheduleType,
    required int? timesPerWeek,
  }) {
    if (scheduleType != ScheduleType.timesPerWeek) return null;
    if (timesPerWeek == null || timesPerWeek < 1 || timesPerWeek > 7) {
      return 'Choose between 1 and 7 times per week.';
    }
    return null;
  }
}
