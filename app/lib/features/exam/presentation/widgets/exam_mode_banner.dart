import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../stats/domain/local_date.dart';
import '../../../today/presentation/today_controller.dart';
import '../exam_mode_providers.dart';

/// Countdown banner shown on Today while an Exam Mode window is active.
class ExamModeBanner extends ConsumerWidget {
  const ExamModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAsync = ref.watch(activeExamModeStreamProvider);
    final today = ref.watch(todayDateProvider);
    final l10n = AppLocalizations.of(context);

    return activeAsync.maybeWhen(
      data: (ExamMode? active) {
        if (active == null) return const SizedBox.shrink();
        final daysLeft = LocalDate.daysBetween(today, active.examDate);
        if (daysLeft < 0) return const SizedBox.shrink();

        final label = daysLeft == 0
            ? l10n.examModeTodayBanner(active.name)
            : l10n.examModeCountdown(daysLeft, active.name);

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            label: label,
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.school_outlined),
                title: Text(label),
                trailing: TextButton(
                  onPressed: () => ref
                      .read(examModeRepositoryProvider)
                      .endEarly(examModeId: active.id, today: today),
                  child: Text(l10n.examModeEndEarlyButton),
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
