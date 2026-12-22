import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import 'exam_mode_providers.dart';

class ExamModeScreen extends ConsumerStatefulWidget {
  const ExamModeScreen({super.key});

  @override
  ConsumerState<ExamModeScreen> createState() => _ExamModeScreenState();
}

class _ExamModeScreenState extends ConsumerState<ExamModeScreen> {
  final TextEditingController _nameController = TextEditingController();
  String? _examDate;
  Set<String> _keepActiveIds = <String>{};
  bool _preselected = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String today) async {
    final todayDt = LocalDate.parse(today);
    final initial = _examDate != null
        ? LocalDate.parse(_examDate!)
        : todayDt.add(const Duration(days: 14));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(todayDt) ? todayDt : initial,
      firstDate: todayDt,
      lastDate: DateTime(todayDt.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() => _examDate = LocalDate.format(picked));
  }

  Future<void> _activate(String today) async {
    final target = _examDate ?? LocalDate.addDays(today, 14);
    setState(() => _saving = true);
    try {
      await ref
          .read(examModeRepositoryProvider)
          .activate(
            name: _nameController.text,
            startDate: today,
            examDate: target,
            keepActiveHabitIds: _keepActiveIds,
          );
      if (mounted) await Navigator.of(context).maybePop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayDateProvider);
    final activeAsync = ref.watch(activeExamModeStreamProvider);
    final habitsAsync = ref.watch(todayHabitsStreamProvider);

    if (_nameController.text.isEmpty) {
      _nameController.text = l10n.examModeDefaultName;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.examModeTitle)),
      body: activeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, StackTrace _) => Center(child: Text('$e')),
        data: (ExamMode? active) {
          if (active != null) {
            final daysLeft = LocalDate.daysBetween(today, active.examDate);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            daysLeft <= 0
                                ? l10n.examModeTodayBanner(active.name)
                                : l10n.examModeCountdown(daysLeft, active.name),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text('${active.startDate} → ${active.examDate}'),
                          const SizedBox(height: 20),
                          FilledButton.tonal(
                            onPressed: () async {
                              await ref
                                  .read(examModeRepositoryProvider)
                                  .endEarly(
                                    examModeId: active.id,
                                    today: today,
                                  );
                              if (context.mounted) {
                                await Navigator.of(context).maybePop();
                              }
                            },
                            child: Text(l10n.examModeEndEarlyButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final selectedDate = _examDate ?? LocalDate.addDays(today, 14);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  TextField(
                    controller: _nameController,
                    maxLength: 60,
                    decoration: InputDecoration(
                      labelText: l10n.examModeNameLabel,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _pickDate(today),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.examModeDateLabel,
                        suffixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(selectedDate),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.examModeKeepActiveLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  habitsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (Object e, StackTrace _) => Text('$e'),
                    data: (List<Habit> habits) {
                      if (!_preselected) {
                        _preselected = true;
                        _keepActiveIds = habits
                            .where(
                              (Habit h) => h.category.toLowerCase() == 'study',
                            )
                            .map((Habit h) => h.id)
                            .toSet();
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: habits.map((Habit h) {
                          final selected = _keepActiveIds.contains(h.id);
                          return FilterChip(
                            label: Text(h.name),
                            selected: selected,
                            onSelected: (bool v) {
                              setState(() {
                                if (v) {
                                  _keepActiveIds.add(h.id);
                                } else {
                                  _keepActiveIds.remove(h.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : () => _activate(today),
                    child: Text(l10n.examModeActivateButton),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
