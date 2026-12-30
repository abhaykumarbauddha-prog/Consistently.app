import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../checkin/domain/checkin_models.dart';
import '../../habits/domain/habit_enums.dart';
import '../domain/weekly_autopsy.dart';
import 'stats_controller.dart';
import 'weekly_autopsy_provider.dart';

/// Opens the 2-step Sunday Reset sheet ("Your Week in Proof" -> "One System Fix").
Future<void> showWeeklyResetSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _WeeklyResetSheet(),
  );
}

class _WeeklyResetSheet extends ConsumerStatefulWidget {
  const _WeeklyResetSheet();

  @override
  ConsumerState<_WeeklyResetSheet> createState() => _WeeklyResetSheetState();
}

class _WeeklyResetSheetState extends ConsumerState<_WeeklyResetSheet> {
  int _step = 0;
  bool _applying = false;

  String _blockerLabel(CheckinBlocker b) => switch (b) {
    CheckinBlocker.tired => 'Tired',
    CheckinBlocker.phoneOrSocialMedia => 'Phone / social media',
    CheckinBlocker.lowMotivation => 'Low motivation',
    CheckinBlocker.tooMuchWork => 'Too much work',
    CheckinBlocker.unexpectedEvent => 'Unexpected event',
    CheckinBlocker.other => 'Other',
  };

  String _bucketLabel(AppLocalizations l10n, TimeOfDayBucket b) => switch (b) {
    TimeOfDayBucket.morning => l10n.bucketMorning,
    TimeOfDayBucket.afternoon => l10n.bucketAfternoon,
    TimeOfDayBucket.evening => l10n.bucketEvening,
    TimeOfDayBucket.anytime => l10n.bucketAnytime,
  };

  String _fixButtonLabel(AutopsySuggestion s) => switch (s.type) {
    AutopsyFixType.moveToMorning => 'Move to Morning',
    AutopsyFixType.lowerTarget25 =>
      'Lower target to ${s.proposedTarget} (-25%)',
    AutopsyFixType.switchToWeekly =>
      'Switch to ${s.proposedTimesPerWeek}x per week',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reportAsync = ref.watch(weeklyAutopsyProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: reportAsync.when(
        loading: () => const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (Object err, StackTrace _) =>
            Text('Could not load weekly summary: $err'),
        data: (WeeklyAutopsyReport report) {
          final suggestion = report.suggestion;

          if (_step == 0) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.weeklyResetProofTitle,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${report.weekStartDate} → ${report.weekEndDate}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${report.weeklyPercent}% weekly consistency',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${report.winsCount} wins · ${report.completedUnits}/${report.scheduledUnits} scheduled',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (report.highestFrictionHabit != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Text(
                            'Highest friction: ${report.highestFrictionHabit!.habitName} '
                            '(${report.highestFrictionHabit!.frictionCount} missed/skipped)',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                        if (report.worstWeekday != null) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            'Worst weekday: ${weekdayName(report.worstWeekday!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if (report.mostMissedBucket != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            'Most missed time: ${_bucketLabel(l10n, report.mostMissedBucket!)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if (report.topBlocker != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            'Top blocker: ${_blockerLabel(report.topBlocker!.blocker)} '
                            '(${report.topBlocker!.count}/${report.topBlocker!.totalWithBlocker})',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => setState(() => _step = 1),
                  child: Text(l10n.weeklyResetSeeFix),
                ),
              ],
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.weeklyResetFixTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              if (suggestion == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      l10n.weeklyResetNoFixNeeded,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          suggestion.habitName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          suggestion.reason,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _applying
                              ? null
                              : () async {
                                  setState(() => _applying = true);
                                  await applyAutopsyFix(ref, suggestion);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                          child: Text(_fixButtonLabel(suggestion)),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.weeklyResetDismiss),
              ),
            ],
          );
        },
      ),
    );
  }
}
