import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../habits/data/habit_repository.dart';
import '../../habits/domain/habit_presets.dart';
import '../../reminders/data/local_notification_service.dart';
import '../../settings/data/settings_repository.dart';

/// 3-screen skippable first-run onboarding flow.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final Set<String> _selectedPresets = <String>{};
  int _pageIndex = 0;
  bool? _reminderGranted;
  bool _finishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);

    try {
      final habitRepo = ref.read(habitRepositoryProvider);
      for (final preset in HabitPreset.defaults) {
        if (!_selectedPresets.contains(preset.name)) continue;
        await habitRepo.create(
          NewHabitInput(
            name: preset.name,
            icon: preset.icon,
            color: preset.color,
            category: preset.category,
            type: preset.type,
            targetValue: preset.targetValue,
            scheduleType: preset.scheduleType,
            scheduleDays: preset.scheduleDays,
            timesPerWeek: preset.timesPerWeek,
            whyNote: preset.whyNote,
          ),
        );
      }

      await ref
          .read(settingsRepositoryProvider)
          .setValue(SettingKeys.onboardingComplete, 'true');

      if (mounted) {
        context.go('/today');
      }
    } finally {
      if (mounted) {
        setState(() => _finishing = false);
      }
    }
  }

  Future<void> _requestReminders() async {
    final granted = await ref
        .read(localNotificationServiceProvider)
        .requestPermissions();
    if (mounted) {
      setState(() => _reminderGranted = granted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          TextButton(
            onPressed: _finishing ? null : _finish,
            child: Text(l10n.onboardingSkip),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (int idx) =>
                        setState(() => _pageIndex = idx),
                    children: <Widget>[
                      _WelcomePage(l10n: l10n),
                      _PresetPickerPage(
                        l10n: l10n,
                        selectedNames: _selectedPresets,
                        onToggle: (String name) {
                          setState(() {
                            if (_selectedPresets.contains(name)) {
                              _selectedPresets.remove(name);
                            } else if (_selectedPresets.length < 3) {
                              _selectedPresets.add(name);
                            }
                          });
                        },
                      ),
                      _ReminderPage(
                        l10n: l10n,
                        granted: _reminderGranted,
                        onEnable: _requestReminders,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      Row(
                        children: List<Widget>.generate(
                          3,
                          (int i) => Container(
                            width: i == _pageIndex ? 20 : 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: i == _pageIndex
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: _finishing
                            ? null
                            : _pageIndex < 2
                            ? () => _pageController.nextPage(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              )
                            : _finish,
                        child: Text(
                          _pageIndex < 2
                              ? l10n.onboardingNext
                              : l10n.onboardingDone,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.grid_on_rounded,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            l10n.onboardingWelcomeTitle,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.onboardingWelcomeBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetPickerPage extends StatelessWidget {
  const _PresetPickerPage({
    required this.l10n,
    required this.selectedNames,
    required this.onToggle,
  });

  final AppLocalizations l10n;
  final Set<String> selectedNames;
  final void Function(String name) onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Text(
          l10n.onboardingHabitsTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.onboardingHabitsBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 16),
        ...HabitPreset.defaults.map((HabitPreset preset) {
          final selected = selectedNames.contains(preset.name);
          final color = habitColorFromHex(preset.color);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              selected: selected,
              button: true,
              label: preset.name,
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.16),
                    child: Icon(habitIconFromKey(preset.icon), color: color),
                  ),
                  title: Text(preset.name),
                  trailing: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                  ),
                  onTap: () => onToggle(preset.name),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ReminderPage extends StatelessWidget {
  const _ReminderPage({
    required this.l10n,
    required this.granted,
    required this.onEnable,
  });

  final AppLocalizations l10n;
  final bool? granted;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.notifications_active_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            l10n.onboardingRemindersTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.onboardingRemindersBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: onEnable,
            icon: const Icon(Icons.notifications_none_rounded),
            label: Text(l10n.onboardingEnableReminders),
          ),
          if (granted == true) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              l10n.onboardingRemindersEnabled,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ] else if (granted == false) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              l10n.onboardingRemindersDenied,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
