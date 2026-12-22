import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/mood_models.dart';
import '../mood_providers.dart';

const List<String> _shortWeekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Factual Mood & Energy insights card on StatsScreen (requires >= 14 entries).
class MoodInsightsCard extends ConsumerWidget {
  const MoodInsightsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final insightsAsync = ref.watch(moodInsightsProvider);

    return insightsAsync.maybeWhen(
      data: (MoodInsights insights) {
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.moodInsightsTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (!insights.hasEnoughData)
                    Text(
                      l10n.moodInsightsNeedMore(insights.totalEntries),
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else ...<Widget>[
                    Text(
                      l10n.moodEnergyByWeekday,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: insights.avgEnergyByWeekday.entries
                          .map(
                            (MapEntry<int, double> e) => Chip(
                              label: Text(
                                '${_shortWeekdays[e.key - 1]}: ${e.value.toStringAsFixed(1)}',
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    if (insights.completionComparison != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        l10n.moodHighCompletionBucket(
                          insights.completionComparison!.highCompletionDays,
                          insights.completionComparison!.highCompletionAvgMood
                                  ?.toStringAsFixed(1) ??
                              '—',
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        l10n.moodLowCompletionBucket(
                          insights.completionComparison!.lowCompletionDays,
                          insights.completionComparison!.lowCompletionAvgMood
                                  ?.toStringAsFixed(1) ??
                              '—',
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
