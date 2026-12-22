import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/locale_provider.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quicklog/domain/hotkey_config.dart';
import '../../stats/domain/streak_engine.dart';
import '../data/backup_service.dart';
import '../data/settings_repository.dart';

final StreamProvider<Map<String, String>> settingsMapProvider =
    StreamProvider<Map<String, String>>(
      (Ref ref) => ref.watch(settingsRepositoryProvider).watchAll(),
    );

const List<String> _accentOptions = <String>[
  '#34D399',
  '#38BDF8',
  '#818CF8',
  '#FB923C',
  '#2DD4BF',
];

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final l10n = AppLocalizations.of(context);
    final settingsAsync = ref.watch(settingsMapProvider);
    final settings = settingsAsync.asData?.value ?? const <String, String>{};
    final accentHex = settings[SettingKeys.accentColor] ?? '#34D399';
    final weekStart =
        int.tryParse(settings[SettingKeys.weekStartDay] ?? '') ??
        DateTime.monday;
    final reminderDefault =
        settings[SettingKeys.reminderDefaultTime] ?? '20:00';
    final hotkeyId = settings[SettingKeys.quickAddHotkey];
    final currentHotkey = QuickAddHotkeyOption.fromId(hotkeyId);
    final remindersSupported =
        !kIsWeb && defaultTargetPlatform != TargetPlatform.linux;
    final isDesktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Appearance', style: textTheme.titleMedium),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const <ButtonSegment<ThemeMode>>[
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_outlined),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.brightness_auto_outlined),
                          ),
                        ],
                        selected: <ThemeMode>{themeMode},
                        onSelectionChanged: (Set<ThemeMode> selection) async {
                          final next = selection.first;
                          ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(next);
                          await ref
                              .read(settingsRepositoryProvider)
                              .setValue(SettingKeys.themeMode, next.name);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text('Accent color', style: textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        children: _accentOptions.map((String hex) {
                          final selected =
                              hex.toUpperCase() == accentHex.toUpperCase();
                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => ref
                                .read(settingsRepositoryProvider)
                                .setValue(SettingKeys.accentColor, hex),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: habitColorFromHex(hex),
                                shape: BoxShape.circle,
                                border: selected
                                    ? Border.all(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.language_rounded),
                      title: Text(l10n.settingsLanguage),
                      trailing: DropdownButton<String>(
                        value: locale.languageCode == 'hi' ? 'hi' : 'en',
                        items: <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: 'en',
                            child: Text(l10n.languageEnglish),
                          ),
                          DropdownMenuItem<String>(
                            value: 'hi',
                            child: Text(l10n.languageHindi),
                          ),
                        ],
                        onChanged: (String? code) {
                          if (code == null) return;
                          ref
                              .read(localeProvider.notifier)
                              .setLocale(Locale(code));
                          ref
                              .read(settingsRepositoryProvider)
                              .setValue(SettingKeys.locale, code);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.calendar_view_week_outlined),
                      title: const Text('Week starts on'),
                      trailing: DropdownButton<int>(
                        value: weekStart == DateTime.sunday
                            ? DateTime.sunday
                            : DateTime.monday,
                        items: const <DropdownMenuItem<int>>[
                          DropdownMenuItem<int>(
                            value: DateTime.monday,
                            child: Text('Monday'),
                          ),
                          DropdownMenuItem<int>(
                            value: DateTime.sunday,
                            child: Text('Sunday'),
                          ),
                        ],
                        onChanged: (int? value) {
                          if (value != null) {
                            ref
                                .read(settingsRepositoryProvider)
                                .setValue(SettingKeys.weekStartDay, '$value');
                          }
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    const ListTile(
                      leading: Icon(Icons.ac_unit_rounded),
                      title: Text('Monthly freeze allowance'),
                      subtitle: Text('Applies per habit each calendar month'),
                      trailing: Text(
                        '${StreakEngine.maxFreezesPerMonth}/month',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Default reminder time'),
                      subtitle: remindersSupported
                          ? null
                          : const Text(
                              'Scheduled reminders are not supported on this platform.',
                            ),
                      trailing: Text(reminderDefault),
                      onTap: () =>
                          _pickDefaultReminder(context, ref, reminderDefault),
                    ),
                    if (isDesktop) ...<Widget>[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.keyboard_outlined),
                        title: const Text('Quick-add hotkey'),
                        trailing: DropdownButton<String>(
                          value: currentHotkey.id,
                          items: QuickAddHotkeyOption.presets
                              .map(
                                (QuickAddHotkeyOption opt) =>
                                    DropdownMenuItem<String>(
                                      value: opt.id,
                                      child: Text(
                                        defaultTargetPlatform ==
                                                TargetPlatform.macOS
                                            ? opt.labelMac
                                            : opt.labelOther,
                                      ),
                                    ),
                              )
                              .toList(),
                          onChanged: (String? id) {
                            if (id == null) return;
                            ref
                                .read(settingsRepositoryProvider)
                                .setValue(SettingKeys.quickAddHotkey, id);
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.archive_outlined),
                  title: const Text('Archived habits'),
                  subtitle: const Text('View, unarchive, or inspect history'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/settings/archived'),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text(
                        'Data & backup',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Export JSON backup'),
                      subtitle: const Text('Full versioned backup (schema v1)'),
                      onTap: () => _exportJson(context, ref),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.table_chart_outlined),
                      title: const Text('Export CSV'),
                      subtitle: const Text('Logs flattened with habit names'),
                      onTap: () => _exportCsv(context, ref),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.upload_file_outlined),
                      title: const Text('Import JSON backup'),
                      subtitle: const Text('Validated merge or replace'),
                      onTap: () => _importJson(context, ref),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        'Delete all data',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      subtitle: const Text('Double-confirmed permanent wipe'),
                      onTap: () => _confirmDeleteAll(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('About Consistently'),
                  subtitle: Text('Offline-first habit tracker · v1.0.0'),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Radius ${AppColors.radiusCard.toInt()} · Local SQLite',
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDefaultReminder(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final parts = current.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 20,
            minute: int.tryParse(parts[1]) ?? 0,
          )
        : const TimeOfDay(hour: 20, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await ref
        .read(settingsRepositoryProvider)
        .setValue(SettingKeys.reminderDefaultTime, formatted);
  }

  Future<void> _exportJson(BuildContext context, WidgetRef ref) async {
    final service = ref.read(backupServiceProvider);
    final json = await service.exportJson();
    final bytes = Uint8List.fromList(utf8.encode(json));
    final uri = await FilePicker.saveFile(
      fileName: 'consistently-backup.json',
      bytes: bytes,
      mimeType: 'application/json',
    );
    if (context.mounted && uri != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('JSON backup exported.')));
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final service = ref.read(backupServiceProvider);
    final csv = await service.exportCsv();
    final bytes = Uint8List.fromList(utf8.encode(csv));
    final uri = await FilePicker.saveFile(
      fileName: 'consistently-logs.csv',
      bytes: bytes,
      mimeType: 'text/csv',
    );
    if (context.mounted && uri != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('CSV exported.')));
    }
  }

  Future<void> _importJson(BuildContext context, WidgetRef ref) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    if (files.isEmpty || !context.mounted) return;

    final mode = await showDialog<ImportMode>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Import mode'),
        content: const Text(
          'Merge keeps existing data and updates matching records. Replace wipes current data first.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, ImportMode.merge),
            child: const Text('Merge'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, ImportMode.replace),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    if (mode == null || !context.mounted) return;

    try {
      final bytes = await files.first.readAsBytes();
      final rawJson = utf8.decode(bytes);
      final summary = await ref
          .read(backupServiceProvider)
          .importJson(rawJson, mode: mode);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${summary.habitsImported} habits, ${summary.logsImported} logs.',
            ),
          ),
        );
      }
    } catch (err) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Import failed: $err')));
      }
    }
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This removes all habits, logs, and settings from this device. Export a JSON backup first if you want to keep a copy.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (firstConfirm != true || !context.mounted) return;

    final secondConfirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Are you absolutely sure?'),
        content: const Text('This action cannot be undone.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );

    if (secondConfirm == true) {
      await ref.read(backupServiceProvider).deleteAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All local data deleted.')),
        );
      }
    }
  }
}
