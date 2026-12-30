import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// User's choice inside the Calm Friction Wall shown before skipping a habit.
enum SkipFrictionChoice { doTwoMin, useHardDay, skipToday }

/// Shows the calm, anti-guilt friction wall before skipping a habit.
///
/// Always displays the user's [identityStatement] at the top (or a gentle
/// fallback line if unset) and offers 3 clear actions:
/// 1. Do 2 min instead
/// 2. Use Hard Day target (when quota remains)
/// 3. Skip for today
Future<SkipFrictionChoice?> showSkipFrictionSheet(
  BuildContext context, {
  required String habitName,
  required String? identityStatement,
  required bool canUseHardDay,
}) {
  return showModalBottomSheet<SkipFrictionChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final theme = Theme.of(sheetContext);
      final trimmed = identityStatement?.trim();
      final hasIdentity = trimmed != null && trimmed.isNotEmpty;

      return Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                color: theme.colorScheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.identitySectionLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasIdentity ? trimmed : l10n.identityFallbackQuote,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.skipWallTitle(habitName),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.skipWallSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.timer_outlined),
                label: Text(l10n.skipWallDoTwoMin),
                onPressed: () =>
                    Navigator.pop(sheetContext, SkipFrictionChoice.doTwoMin),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.bolt_rounded),
                label: Text(l10n.skipWallUseHardDay),
                onPressed: canUseHardDay
                    ? () => Navigator.pop(
                        sheetContext,
                        SkipFrictionChoice.useHardDay,
                      )
                    : null,
              ),
              if (!canUseHardDay) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  l10n.skipWallHardDayCapNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    Navigator.pop(sheetContext, SkipFrictionChoice.skipToday),
                child: Text(l10n.skipWallSkipForToday),
              ),
            ],
          ),
        ),
      );
    },
  );
}
