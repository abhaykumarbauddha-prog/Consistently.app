import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/workspace_modules.dart';
import '../../settings/presentation/workspace_modules_provider.dart';
import '../data/habit_repository.dart';
import '../domain/habit_enums.dart';
import '../domain/habit_presets.dart';

const List<String> _iconKeys = <String>[
  'code',
  'study',
  'gym',
  'read',
  'sleep',
  'water',
  'exam',
  'check',
];

const List<String> _categories = <String>[
  'general',
  'coding',
  'college',
  'fitness',
  'learning',
  'health',
];

const List<String> _colorHexOptions = <String>[
  '#34D399',
  '#38BDF8',
  '#818CF8',
  '#F472B6',
  '#FB923C',
  '#FACC15',
  '#2DD4BF',
  '#A78BFA',
];

const Map<int, String> _weekdayLabels = <int, String>{
  1: 'M',
  2: 'T',
  3: 'W',
  4: 'T',
  5: 'F',
  6: 'S',
  7: 'S',
};

/// Opens the Add/Edit Habit form as a bottom sheet on mobile (< 800px)
/// and as a dialog on desktop (>= 800px).
Future<bool?> showHabitFormModal(
  BuildContext context, {
  Habit? existing,
  HabitPreset? preset,
}) {
  final isWide = MediaQuery.sizeOf(context).width >= 800;

  if (isWide) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 760),
          child: HabitFormView(existing: existing, preset: preset),
        ),
      ),
    );
  }

  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.92,
        ),
        child: HabitFormView(existing: existing, preset: preset),
      ),
    ),
  );
}

class HabitFormView extends ConsumerStatefulWidget {
  const HabitFormView({this.existing, this.preset, super.key});

  final Habit? existing;
  final HabitPreset? preset;

  @override
  ConsumerState<HabitFormView> createState() => _HabitFormViewState();
}

class _HabitFormViewState extends ConsumerState<HabitFormView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _tinyTargetController;
  late final TextEditingController _whyController;
  late final TextEditingController _cueController;

  late String _icon;
  late String _color;
  late String _category;
  late HabitType _type;
  late ScheduleType _scheduleType;
  late Set<int> _scheduleDays;
  late int _timesPerWeek;
  late TimeOfDayBucket _timeOfDay;
  String? _reminderTime;

  String? _scheduleError;
  bool _saving = false;
  bool _dismissedKeystoneTip = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final p = widget.preset;

    _nameController = TextEditingController(text: e?.name ?? p?.name ?? '');
    _targetController = TextEditingController(
      text: (e?.targetValue ?? p?.targetValue)?.toString() ?? '',
    );
    _tinyTargetController = TextEditingController(
      text: e?.tinyTarget?.toString() ?? '',
    );
    _whyController = TextEditingController(
      text: e?.whyNote ?? p?.whyNote ?? '',
    );
    _cueController = TextEditingController(text: e?.cueText ?? '');

    _icon = e?.icon ?? p?.icon ?? 'code';
    _color = e?.color ?? p?.color ?? '#34D399';
    _category = e?.category ?? p?.category ?? 'general';
    _type = e?.type ?? p?.type ?? HabitType.yesNo;
    _scheduleType = e?.scheduleType ?? p?.scheduleType ?? ScheduleType.daily;
    _scheduleDays = (e?.scheduleDays ?? p?.scheduleDays ?? const <int>[1, 3, 5])
        .toSet();
    _timesPerWeek = e?.timesPerWeek ?? p?.timesPerWeek ?? 3;
    _timeOfDay = e?.timeOfDay ?? TimeOfDayBucket.anytime;
    _reminderTime = e?.reminderTime;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _tinyTargetController.dispose();
    _whyController.dispose();
    _cueController.dispose();
    super.dispose();
  }

  void _applyPreset(HabitPreset preset) {
    setState(() {
      _nameController.text = preset.name;
      _targetController.text = preset.targetValue?.toString() ?? '';
      _whyController.text = preset.whyNote ?? '';
      _icon = preset.icon;
      _color = preset.color;
      _category = preset.category;
      _type = preset.type;
      _scheduleType = preset.scheduleType;
      _scheduleDays = preset.scheduleDays.isEmpty
          ? <int>{1, 3, 5}
          : preset.scheduleDays.toSet();
      _timesPerWeek = preset.timesPerWeek ?? 3;
      _scheduleError = null;
    });
  }

  Future<void> _pickReminderTime() async {
    final initialParts = _reminderTime?.split(':');
    final initial = initialParts != null && initialParts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(initialParts[0]) ?? 8,
            minute: int.tryParse(initialParts[1]) ?? 0,
          )
        : const TimeOfDay(hour: 8, minute: 0);

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => _reminderTime = '$hh:$mm');
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final daysError = HabitFormValidator.validateScheduleDays(
      scheduleType: _scheduleType,
      selectedDays: _scheduleDays.toList(),
    );
    final weeklyError = HabitFormValidator.validateTimesPerWeek(
      scheduleType: _scheduleType,
      timesPerWeek: _timesPerWeek,
    );
    setState(() => _scheduleError = daysError ?? weeklyError);

    if (!formValid || _scheduleError != null) return;

    setState(() => _saving = true);
    try {
      final repo = ref.read(habitRepositoryProvider);
      final name = _nameController.text.trim();
      final target = _type == HabitType.yesNo
          ? null
          : int.parse(_targetController.text.trim());
      final tinyRaw = _tinyTargetController.text.trim();
      final tinyTarget = _type == HabitType.yesNo || tinyRaw.isEmpty
          ? null
          : int.tryParse(tinyRaw);
      final days = _scheduleType == ScheduleType.weekdays
          ? (_scheduleDays.toList()..sort())
          : const <int>[];
      final timesPerWeek = _scheduleType == ScheduleType.timesPerWeek
          ? _timesPerWeek
          : null;
      final why = _whyController.text.trim().isEmpty
          ? null
          : _whyController.text.trim();
      final cue = _cueController.text.trim().isEmpty
          ? null
          : _cueController.text.trim();

      if (_isEditing) {
        final existing = widget.existing!;
        await repo.update(
          existing.copyWith(
            name: name,
            icon: _icon,
            color: _color,
            category: _category,
            type: _type,
            targetValue: Value<int?>(target),
            tinyTarget: Value<int?>(tinyTarget),
            scheduleType: _scheduleType,
            scheduleDays: days,
            timesPerWeek: Value<int?>(timesPerWeek),
            reminderTime: Value<String?>(_reminderTime),
            whyNote: Value<String?>(why),
            cueText: Value<String?>(cue),
            timeOfDay: _timeOfDay,
          ),
        );
      } else {
        await repo.create(
          NewHabitInput(
            name: name,
            icon: _icon,
            color: _color,
            category: _category,
            type: _type,
            targetValue: target,
            tinyTarget: tinyTarget,
            scheduleType: _scheduleType,
            scheduleDays: days,
            timesPerWeek: timesPerWeek,
            reminderTime: _reminderTime,
            whyNote: why,
            cueText: cue,
            timeOfDay: _timeOfDay,
          ),
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final modules = ref.watch(workspaceModulesProvider);
    final activeHabitCount = ref.watch(activeHabitCountProvider);
    final showKeystoneTip =
        !_isEditing &&
        !_dismissedKeystoneTip &&
        WorkspaceModules.shouldShowKeystoneTip(
          activeHabitCount: activeHabitCount,
          daysSinceFirstLaunch: modules.daysSinceFirstLaunch,
        );
    final previewColor = habitColorFromHex(_color);
    final previewName = _nameController.text.trim().isEmpty
        ? 'Your habit'
        : _nameController.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _isEditing ? 'Edit habit' : 'New habit',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              shrinkWrap: true,
              children: <Widget>[
                // Live preview card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          backgroundColor: previewColor.withValues(alpha: 0.16),
                          child: Icon(
                            habitIconFromKey(_icon),
                            color: previewColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                previewName,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _type == HabitType.yesNo
                                    ? _category
                                    : '$_category · ${_targetController.text.trim().isEmpty ? '0' : _targetController.text.trim()} ${_type == HabitType.timed ? 'min' : 'count'}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.radio_button_unchecked_rounded,
                          color: previewColor,
                        ),
                      ],
                    ),
                  ),
                ),

                if (showKeystoneTip) ...<Widget>[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Card(
                      color: theme.colorScheme.surfaceContainerHigh,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.keystoneHabitTip,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _dismissedKeystoneTip = true),
                              child: Text(l10n.keystoneHabitProceedButton),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                if (!_isEditing) ...<Widget>[
                  const SizedBox(height: 16),
                  Text('Quick presets', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: HabitPreset.defaults
                          .map(
                            (HabitPreset preset) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                avatar: Icon(
                                  habitIconFromKey(preset.icon),
                                  size: 16,
                                ),
                                label: Text(preset.name),
                                onPressed: () => _applyPreset(preset),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                TextFormField(
                  controller: _nameController,
                  maxLength: HabitFormValidator.maxNameLength,
                  decoration: const InputDecoration(
                    labelText: 'Habit name *',
                    hintText: 'e.g. Code practice',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: HabitFormValidator.validateName,
                ),

                const SizedBox(height: 12),
                Text('Icon', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _iconKeys.map((String key) {
                    final selected = key == _icon;
                    return ChoiceChip(
                      selected: selected,
                      label: Icon(habitIconFromKey(key), size: 18),
                      onSelected: (_) => setState(() => _icon = key),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),
                Text('Color', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _colorHexOptions.map((String hex) {
                    final color = habitColorFromHex(hex);
                    final selected = hex.toUpperCase() == _color.toUpperCase();
                    return InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _color = hex),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: theme.colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .map(
                        (String c) =>
                            DropdownMenuItem<String>(value: c, child: Text(c)),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),

                const SizedBox(height: 16),
                Text('Type', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<HabitType>(
                  segments: const <ButtonSegment<HabitType>>[
                    ButtonSegment<HabitType>(
                      value: HabitType.yesNo,
                      label: Text('Yes/No'),
                    ),
                    ButtonSegment<HabitType>(
                      value: HabitType.count,
                      label: Text('Count'),
                    ),
                    ButtonSegment<HabitType>(
                      value: HabitType.timed,
                      label: Text('Timed'),
                    ),
                  ],
                  selected: <HabitType>{_type},
                  onSelectionChanged: (Set<HabitType> selected) {
                    setState(() => _type = selected.first);
                  },
                ),

                if (_type != HabitType.yesNo) ...<Widget>[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _targetController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      labelText: _type == HabitType.timed
                          ? 'Target minutes *'
                          : 'Target count *',
                      hintText: _type == HabitType.timed ? '60' : '8',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (String? val) =>
                        HabitFormValidator.validateTargetValue(
                          type: _type,
                          raw: val,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tinyTargetController,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Tiny target (Hard day, optional)',
                      hintText: 'Leave blank for 1/3 of target (min 1)',
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Text('Schedule', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<ScheduleType>(
                  segments: const <ButtonSegment<ScheduleType>>[
                    ButtonSegment<ScheduleType>(
                      value: ScheduleType.daily,
                      label: Text('Daily'),
                    ),
                    ButtonSegment<ScheduleType>(
                      value: ScheduleType.weekdays,
                      label: Text('Weekdays'),
                    ),
                    ButtonSegment<ScheduleType>(
                      value: ScheduleType.timesPerWeek,
                      label: Text('X/week'),
                    ),
                  ],
                  selected: <ScheduleType>{_scheduleType},
                  onSelectionChanged: (Set<ScheduleType> selected) {
                    setState(() {
                      _scheduleType = selected.first;
                      _scheduleError = null;
                    });
                  },
                ),

                if (_scheduleType == ScheduleType.weekdays) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _weekdayLabels.entries.map((
                      MapEntry<int, String> entry,
                    ) {
                      final selected = _scheduleDays.contains(entry.key);
                      return FilterChip(
                        selected: selected,
                        label: Text(entry.value),
                        onSelected: (bool value) {
                          setState(() {
                            if (value) {
                              _scheduleDays.add(entry.key);
                            } else {
                              _scheduleDays.remove(entry.key);
                            }
                            _scheduleError = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],

                if (_scheduleType == ScheduleType.timesPerWeek) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      const Text('Times per week:'),
                      const SizedBox(width: 12),
                      DropdownButton<int>(
                        value: _timesPerWeek,
                        items: List<int>.generate(7, (int i) => i + 1)
                            .map(
                              (int count) => DropdownMenuItem<int>(
                                value: count,
                                child: Text('$count days'),
                              ),
                            )
                            .toList(),
                        onChanged: (int? value) {
                          if (value != null) {
                            setState(() => _timesPerWeek = value);
                          }
                        },
                      ),
                    ],
                  ),
                ],

                if (_scheduleError != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    _scheduleError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: Text(
                    _reminderTime == null
                        ? 'Reminder time (optional)'
                        : 'Reminder: $_reminderTime',
                  ),
                  subtitle: Text(
                    (kIsWeb || defaultTargetPlatform == TargetPlatform.linux)
                        ? 'Scheduled reminders are not supported on this platform.'
                        : 'Stored locally for habit reminders.',
                  ),
                  trailing: _reminderTime == null
                      ? TextButton(
                          onPressed: _pickReminderTime,
                          child: const Text('Set'),
                        )
                      : IconButton(
                          tooltip: 'Clear reminder',
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() => _reminderTime = null),
                        ),
                  onTap: _pickReminderTime,
                ),

                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context).timeOfDayLabel,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: TimeOfDayBucket.values.map((TimeOfDayBucket b) {
                    final l10n = AppLocalizations.of(context);
                    final label = switch (b) {
                      TimeOfDayBucket.morning => l10n.bucketMorning,
                      TimeOfDayBucket.afternoon => l10n.bucketAfternoon,
                      TimeOfDayBucket.evening => l10n.bucketEvening,
                      TimeOfDayBucket.anytime => l10n.bucketAnytime,
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: _timeOfDay == b,
                      onSelected: (_) => setState(() => _timeOfDay = b),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 12),
                TextFormField(
                  controller: _cueController,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'When & where (cue, optional)',
                    hintText: 'After dinner, at my desk',
                  ),
                ),

                const SizedBox(height: 12),
                TextFormField(
                  controller: _whyController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Why this matters (optional)',
                    hintText: 'Remind yourself why you started...',
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_isEditing ? 'Save changes' : 'Create habit'),
            ),
          ),
        ),
      ],
    );
  }
}
