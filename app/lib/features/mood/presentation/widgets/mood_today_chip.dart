import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../today/presentation/today_controller.dart';
import '../mood_providers.dart';
import '../mood_sheet.dart';

/// Quick `"How are you today?"` chip shown on Today (edits today only).
class MoodTodayChip extends ConsumerWidget {
  const MoodTodayChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayDateProvider);
    final moodAsync = ref.watch(todayMoodStreamProvider);

    return moodAsync.maybeWhen(
      data: (MoodLog? log) {
        final label = log == null
            ? l10n.moodChipLabel
            : l10n.moodLoggedLabel(log.mood, log.energy);
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: label,
              child: ActionChip(
                avatar: const Icon(
                  Icons.sentiment_satisfied_outlined,
                  size: 18,
                ),
                label: Text(label),
                onPressed: () => showMoodEnergySheet(
                  context,
                  date: today,
                  initialMood: log?.mood ?? 3,
                  initialEnergy: log?.energy ?? 3,
                ),
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
