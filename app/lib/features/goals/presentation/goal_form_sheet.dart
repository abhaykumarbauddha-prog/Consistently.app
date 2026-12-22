import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/goal_progress.dart';

/// Opens the Add/Edit Goal form (bottom sheet on mobile, dialog on desktop).
Future<bool?> showGoalFormModal(
  BuildContext context, {
  Goal? existing,
  List<String> initialHabitIds = const <String>[],
}) {
  final isWide = MediaQuery.sizeOf(context).width >= 600;
  final form = _GoalFormContent(
    existing: existing,
    initialHabitIds: initialHabitIds,
  );

  if (isWide) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: form,
        ),
      ),
    );
  }

  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: form,
    ),
  );
}

class _GoalFormContent extends ConsumerStatefulWidget {
  const _GoalFormContent({this.existing, required this.initialHabitIds});

  final Goal? existing;
  final List<String> initialHabitIds;

  @override
  ConsumerState<_GoalFormContent> createState() => _GoalFormContentState();
}

class _GoalFormContentState extends ConsumerState<_GoalFormContent> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late Set<String> _selectedHabitIds;
  String? _targetDate;
  String? _titleError;
  String? _dateError;
  bool _saving = false;

  bool get _isCreating => widget.existing == null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existing?.title ?? '',
    );
    _notesController = TextEditingController(
      text: widget.existing?.notes ?? '',
    );
    _selectedHabitIds = widget.initialHabitIds.toSet();
    _targetDate = widget.existing?.targetDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String today) async {
    final todayDt = LocalDate.parse(today);
    final initial = _targetDate != null
        ? LocalDate.parse(_targetDate!)
        : todayDt.add(const Duration(days: 30));
    final firstDate = _isCreating ? todayDt : DateTime(2020);
    final safeInitial = initial.isBefore(firstDate) ? firstDate : initial;

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: DateTime(todayDt.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _targetDate = LocalDate.format(picked);
      _dateError = null;
    });
  }

  Future<void> _save() async {
    final today = ref.read(todayDateProvider);
    final titleErr = GoalValidator.validateTitle(_titleController.text);
    final dateErr = GoalValidator.validateTargetDate(
      targetDate: _targetDate,
      today: today,
      isCreating: _isCreating,
    );

    if (titleErr != null || dateErr != null) {
      setState(() {
        _titleError = titleErr;
        _dateError = dateErr;
      });
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(goalRepositoryProvider);
      if (_isCreating) {
        await repo.create(
          title: _titleController.text,
          notes: _notesController.text,
          targetDate: _targetDate!,
          habitIds: _selectedHabitIds.toList(),
        );
      } else {
        await repo.update(
          id: widget.existing!.id,
          title: _titleController.text,
          notes: _notesController.text,
          targetDate: _targetDate!,
          habitIds: _selectedHabitIds.toList(),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayDateProvider);
    final habitsAsync = ref.watch(todayHabitsStreamProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            _isCreating ? l10n.goalsAdd : l10n.goalsEdit,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            maxLength: GoalValidator.maxTitleLength,
            decoration: InputDecoration(
              labelText: l10n.goalsFieldTitle,
              errorText: _titleError,
            ),
            onChanged: (_) {
              if (_titleError != null) setState(() => _titleError = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(labelText: l10n.goalsFieldNotes),
          ),
          const SizedBox(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _pickDate(today),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.goalsFieldTargetDate,
                errorText: _dateError,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(_targetDate ?? today),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.goalsFieldLinkedHabits,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          habitsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (Object e, StackTrace _) => Text('$e'),
            data: (List<Habit> habits) {
              if (habits.isEmpty) {
                return Text(
                  l10n.goalsNoActiveLinks,
                  style: Theme.of(context).textTheme.bodySmall,
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: habits
                    .map(
                      (Habit h) => FilterChip(
                        label: Text(h.name),
                        selected: _selectedHabitIds.contains(h.id),
                        onSelected: (bool selected) {
                          setState(() {
                            if (selected) {
                              _selectedHabitIds.add(h.id);
                            } else {
                              _selectedHabitIds.remove(h.id);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_isCreating ? l10n.goalsAdd : l10n.goalsEdit),
          ),
        ],
      ),
    );
  }
}
