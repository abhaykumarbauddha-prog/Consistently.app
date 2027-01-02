import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/update_manifest.dart';
import 'update_controller.dart';

/// Shows the calm Update Sheet displaying version, release notes, live
/// download progress, SHA-256 verification status, and Skip / Update Now.
Future<void> showUpdateSheet(BuildContext context, UpdateManifest manifest) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _UpdateSheet(manifest: manifest),
  );
}

class _UpdateSheet extends ConsumerWidget {
  const _UpdateSheet({required this.manifest});

  final UpdateManifest manifest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final updateState = ref.watch(updateStateProvider);
    final controller = ref.read(updateStateProvider.notifier);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.system_update_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.updateAvailableTitle(manifest.latestVersion),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.updatePrivacyNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            if (manifest.releaseNotes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(l10n.updateWhatsNewLabel, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              ...manifest.releaseNotes.map(
                (String note) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('•  '),
                      Expanded(
                        child: Text(note, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (!kIsWeb &&
                (defaultTargetPlatform == TargetPlatform.macOS ||
                    defaultTargetPlatform == TargetPlatform.windows ||
                    defaultTargetPlatform == TargetPlatform.linux)) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _desktopInstallHint(defaultTargetPlatform),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ],
            if (updateState.downloading) ...<Widget>[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: updateState.progress),
              const SizedBox(height: 6),
              Text(
                '${(updateState.progress * 100).round()}%',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium,
              ),
            ],
            if (updateState.errorMessage != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                updateState.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (updateState.downloading)
              OutlinedButton(
                onPressed: controller.cancelDownload,
                child: Text(l10n.updateCancelButton),
              )
            else ...<Widget>[
              FilledButton.icon(
                icon: const Icon(Icons.download_rounded),
                label: Text(l10n.updateNowButton),
                onPressed: () => controller.downloadAndInstall(manifest),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  await controller.skipVersion(manifest.latestVersion);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text(l10n.updateSkipVersionButton),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _desktopInstallHint(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.macOS =>
        'macOS: downloads & verifies the DMG, then opens it. Drag Consistently to Applications to finish updating.',
      TargetPlatform.windows =>
        'Windows: downloads & verifies the ZIP, then opens it. Extract the folder to replace the app.',
      TargetPlatform.linux =>
        'Linux: downloads & verifies the tar.gz archive, then opens it. Extract to replace the app.',
      _ => '',
    };
  }
}
