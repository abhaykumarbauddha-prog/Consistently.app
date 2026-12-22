/// Blocker tags for evening check-in stored as explicit wire text.
enum CheckinBlocker {
  tired('tired'),
  phoneOrSocialMedia('phone_or_social_media'),
  lowMotivation('low_motivation'),
  tooMuchWork('too_much_work'),
  unexpectedEvent('unexpected_event'),
  other('other');

  const CheckinBlocker(this.wireValue);

  final String wireValue;

  static CheckinBlocker fromWire(String value) {
    return CheckinBlocker.values.firstWhere(
      (CheckinBlocker b) => b.wireValue == value,
      orElse: () => throw FormatException('Unknown CheckinBlocker: $value'),
    );
  }
}

/// Pure-Dart snapshot of a daily priority item.
class DailyPriorityEntry {
  const DailyPriorityEntry({required this.date, required this.done});

  final String date;
  final bool done;
}

/// Pure-Dart snapshot of an evening check-in.
class EveningCheckinEntry {
  const EveningCheckinEntry({required this.date, required this.blocker});

  final String date;
  final CheckinBlocker? blocker;
}

/// Factual blocker frequency summary ("X on n of m check-ins").
class TopBlockerInsight {
  const TopBlockerInsight({
    required this.blocker,
    required this.count,
    required this.totalWithBlocker,
  });

  final CheckinBlocker blocker;
  final int count;
  final int totalWithBlocker;
}

/// Pure-Dart factual insights for Daily Top 3 and evening check-ins.
class CheckinInsights {
  const CheckinInsights({
    required this.prioritiesCompletionRate7,
    required this.prioritiesDone7,
    required this.prioritiesTotal7,
    required this.topBlocker30,
    required this.checkinsWithBlocker30,
  });

  /// Completion rate in `0.0..1.0` across last 7 days (`null` if zero items).
  final double? prioritiesCompletionRate7;
  final int prioritiesDone7;
  final int prioritiesTotal7;

  /// Most common blocker over the last 30 days, ONLY when there are at least
  /// 7 check-ins with a blocker. No causal wording or generated advice.
  final TopBlockerInsight? topBlocker30;
  final int checkinsWithBlocker30;
}

/// Pure-Dart calculator for Top 3 and evening check-in insights.
abstract final class CheckinInsightsCalculator {
  static const int maxPrioritiesPerDay = 3;
  static const int maxTitleLength = 80;
  static const int maxNoteLength = 200;
  static const int minBlockersForInsight = 7;
  static const int eveningPromptHour = 18;

  static CheckinInsights compute({
    required List<DailyPriorityEntry> priorities7Days,
    required List<EveningCheckinEntry> checkins30Days,
  }) {
    final total7 = priorities7Days.length;
    final done7 = priorities7Days
        .where((DailyPriorityEntry p) => p.done)
        .length;
    final rate7 = total7 == 0 ? null : done7 / total7;

    final counts = <CheckinBlocker, int>{};
    var totalWithBlocker = 0;
    for (final c in checkins30Days) {
      final b = c.blocker;
      if (b == null) continue;
      totalWithBlocker++;
      counts[b] = (counts[b] ?? 0) + 1;
    }

    TopBlockerInsight? top;
    if (totalWithBlocker >= minBlockersForInsight && counts.isNotEmpty) {
      CheckinBlocker bestBlocker = counts.keys.first;
      var bestCount = counts[bestBlocker]!;
      for (final entry in counts.entries) {
        if (entry.value > bestCount) {
          bestBlocker = entry.key;
          bestCount = entry.value;
        }
      }
      top = TopBlockerInsight(
        blocker: bestBlocker,
        count: bestCount,
        totalWithBlocker: totalWithBlocker,
      );
    }

    return CheckinInsights(
      prioritiesCompletionRate7: rate7,
      prioritiesDone7: done7,
      prioritiesTotal7: total7,
      topBlocker30: top,
      checkinsWithBlocker30: totalWithBlocker,
    );
  }

  /// Shows gentle check-in prompt on Today after 18:00 local time.
  static bool shouldShowEveningPrompt({required int localHour}) {
    return localHour >= eveningPromptHour;
  }
}

/// Pure-Dart validation helpers for priorities and check-in notes.
abstract final class CheckinValidator {
  static String? validateTitle(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'Title is required.';
    if (trimmed.length > CheckinInsightsCalculator.maxTitleLength) {
      return 'Title must be ${CheckinInsightsCalculator.maxTitleLength} characters or fewer.';
    }
    return null;
  }

  static String? validateNote(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.length > CheckinInsightsCalculator.maxNoteLength) {
      return 'Note must be ${CheckinInsightsCalculator.maxNoteLength} characters or fewer.';
    }
    return null;
  }
}
