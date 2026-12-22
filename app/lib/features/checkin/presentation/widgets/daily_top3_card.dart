import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../today/presentation/today_controller.dart';
import '../../domain/checkin_models.dart';
import '../checkin_providers.dart';

/// Collapsible Daily Top 3 card on Today with quick add, check-off, reorder,
/// and delete. Completely separate from habits and streaks.
class DailyTop3Card extends ConsumerStatefulWidget {
  const DailyTop3Card({super.key});

  @override
  ConsumerState<DailyTop3Card> createState() => _DailyTop3CardState();
}

class _DailyTop3CardState extends ConsumerState<DailyTop3Card> {
  final TextEditingController _controller = TextEditingController();
  bool _expanded = true;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final text = _controller.text;
    final validation = CheckinValidator.validateTitle(text);
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    final today = ref.read(todayDateProvider);
    await ref
        .read(checkinRepositoryProvider)
        .addPriority(date: today, title: text);
    _controller.clear();
    if (mounted) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prioritiesAsync = ref.watch(todayPrioritiesStreamProvider);

    return prioritiesAsync.maybeWhen(
      data: (List<DailyPriority> items) {
        final doneCount = items.where((DailyPriority p) => p.done).length;
        final atLimit =
            items.length >= CheckinInsightsCalculator.maxPrioritiesPerDay;

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            child: Column(
              children: <Widget>[
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.checklist_rounded, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${l10n.top3Title} ($doneCount/${items.length})',
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        Icon(
                          _expanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              l10n.top3Empty,
                              style: theme.textTheme.bodySmall,
                            ),
                          )
                        else
                          ReorderableListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: items.length,
                            onReorder: (int oldIndex, int newIndex) async {
                              if (newIndex > oldIndex) newIndex -= 1;
                              final ids = items
                                  .map((DailyPriority p) => p.id)
                                  .toList();
                              final moved = ids.removeAt(oldIndex);
                              ids.insert(newIndex, moved);
                              await ref
                                  .read(checkinRepositoryProvider)
                                  .reorderPriorities(
                                    ref.read(todayDateProvider),
                                    ids,
                                  );
                            },
                            itemBuilder: (BuildContext ctx, int index) {
                              final p = items[index];
                              return ListTile(
                                key: ValueKey<String>(p.id),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                leading: Checkbox(
                                  value: p.done,
                                  onChanged: (bool? v) => ref
                                      .read(checkinRepositoryProvider)
                                      .togglePriorityDone(p.id, v ?? false),
                                ),
                                title: Text(
                                  p.title,
                                  style: TextStyle(
                                    decoration: p.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    IconButton(
                                      tooltip: 'Delete',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () => ref
                                          .read(checkinRepositoryProvider)
                                          .softDeletePriority(p.id),
                                    ),
                                    if (items.length > 1)
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: const Icon(
                                          Icons.drag_handle_rounded,
                                          size: 18,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 6),
                        if (atLimit)
                          Text(
                            l10n.top3LimitReached,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        else
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  maxLength:
                                      CheckinInsightsCalculator.maxTitleLength,
                                  decoration: InputDecoration(
                                    hintText: l10n.top3AddHint,
                                    errorText: _error,
                                    counterText: '',
                                    isDense: true,
                                  ),
                                  onSubmitted: (_) => _add(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: _add,
                                child: Text(l10n.top3AddButton),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
