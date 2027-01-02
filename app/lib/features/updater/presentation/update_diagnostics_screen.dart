import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/update_policy.dart';
import 'update_controller.dart';
import 'update_sheet.dart';

/// Displays transparent in-app update diagnostics under Settings > About.
class UpdateDiagnosticsScreen extends ConsumerWidget {
  const UpdateDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateStateProvider);
    final controller = ref.read(updateStateProvider.notifier);
    final manifest = state.lastEvaluatedManifest ?? state.availableManifest;

    final installedLabel = state.installedVersion.isEmpty
        ? 'Tap "Check now" to load'
        : 'v${state.installedVersion}+${state.installedBuild}';
    final manifestLabel = manifest == null
        ? 'Not fetched yet'
        : 'v${manifest.latestVersion}+${manifest.latestBuild}';
    final comparison = UpdatePolicy.comparisonSummary(
      currentVersion: state.installedVersion,
      currentBuild: state.installedBuild,
      skippedVersion: state.skippedVersion,
      manifest: manifest,
    );
    final platformKey = state.chosenPlatformKey.isEmpty
        ? 'Unresolved'
        : state.chosenPlatformKey;
    final chosenArtifact = manifest?.artifactForPlatform(platformKey);
    final chosenAssetLabel =
        chosenArtifact?.downloadUrl ?? chosenArtifact?.storeUrl ?? 'None';
    final lastCheckLabel = state.lastCheckedAtUtc == null
        ? 'Never'
        : state.lastCheckedAtUtc!.toLocal().toIso8601String();

    return Scaffold(
      appBar: AppBar(title: const Text('Update diagnostics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Column(
              children: <Widget>[
                _DiagTile(label: 'Installed version', value: installedLabel),
                const Divider(height: 1),
                const _DiagTile(
                  label: 'Manifest URL',
                  value: UpdatePolicy.manifestUrl,
                ),
                const Divider(height: 1),
                _DiagTile(label: 'Last check time', value: lastCheckLabel),
                const Divider(height: 1),
                _DiagTile(label: 'Latest in manifest', value: manifestLabel),
                const Divider(height: 1),
                _DiagTile(label: 'Comparison result', value: comparison),
                const Divider(height: 1),
                _DiagTile(
                  label: 'Chosen platform ($platformKey)',
                  value: chosenAssetLabel,
                ),
                const Divider(height: 1),
                _DiagTile(
                  label: 'Last error',
                  value: state.errorMessage ?? 'None',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: state.checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            label: const Text('Check now'),
            onPressed: state.checking
                ? null
                : () async {
                    final found = await controller.checkForUpdates(
                      manual: true,
                    );
                    if (!context.mounted) return;
                    if (found != null) {
                      await showUpdateSheet(context, found);
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _DiagTile extends StatelessWidget {
  const _DiagTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(title: Text(label), subtitle: SelectableText(value));
  }
}
