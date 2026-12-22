import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/checkin_models.dart';
import '../checkin_providers.dart';

/// Gentle prompt shown on Today after 18:00 local time if check-in not saved yet.
class EveningCheckinPromptCard extends ConsumerWidget {
  const EveningCheckinPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = ref.watch(localHourProvider);
    if (!CheckinInsightsCalculator.shouldShowEveningPrompt(localHour: hour)) {
      return const SizedBox.shrink();
    }

    final checkinAsync = ref.watch(todayCheckinStreamProvider);
    final l10n = AppLocalizations.of(context);

    return checkinAsync.maybeWhen(
      data: (checkin) {
        if (checkin != null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.nights_stay_outlined),
              title: Text(l10n.checkinPromptTitle),
              trailing: FilledButton.tonal(
                onPressed: () => context.push('/checkin'),
                child: Text(l10n.checkinPromptAction),
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
