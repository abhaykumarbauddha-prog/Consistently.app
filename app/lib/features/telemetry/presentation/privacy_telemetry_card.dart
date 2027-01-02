import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'telemetry_controller.dart';

/// Plain-language opt-in Privacy & Telemetry settings card (default OFF).
class PrivacyTelemetryCard extends ConsumerWidget {
  const PrivacyTelemetryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final telemetry = ref.watch(telemetryControllerProvider);
    final controller = ref.read(telemetryControllerProvider.notifier);
    final theme = Theme.of(context);
    final previewJson = telemetry.previewPayload == null
        ? '{}'
        : const JsonEncoder.withIndent('  ').convert(telemetry.previewPayload);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Privacy & Telemetry',
              style: theme.textTheme.titleMedium,
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.shield_outlined),
            title: const Text('Share Anonymous Usage Stats'),
            subtitle: const Text(
              'Off by default. Zero network calls when disabled.',
            ),
            value: telemetry.enabled,
            onChanged: (bool value) => controller.setEnabled(value),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'If enabled, sends only: OS & major version, app version, generic device model, '
              'and approximate country/region (derived transiently — IP is never stored). '
              'NEVER sends habits, mood logs, notes, emails, GPS, IP address, or personal device names. '
              'If you are under 18, please keep this off or ask a parent/guardian first.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
          ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            title: const Text('Preview exact data sent'),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SelectableText(
                        previewJson,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Server-side only: derives coarse country_code & region in memory from edge headers (IP is never logged or stored).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
