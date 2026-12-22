import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/checkin_models.dart';
import 'blocker_label.dart';
import 'checkin_providers.dart';

class EveningCheckinScreen extends ConsumerStatefulWidget {
  const EveningCheckinScreen({super.key});

  @override
  ConsumerState<EveningCheckinScreen> createState() =>
      _EveningCheckinScreenState();
}

class _EveningCheckinScreenState extends ConsumerState<EveningCheckinScreen> {
  final TextEditingController _noteController = TextEditingController();
  CheckinBlocker? _selectedBlocker;
  bool _hydrated = false;
  bool _saving = false;
  String? _noteError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final validation = CheckinValidator.validateNote(_noteController.text);
    if (validation != null) {
      setState(() => _noteError = validation);
      return;
    }
    setState(() => _saving = true);
    try {
      final today = ref.read(todayDateProvider);
      await ref
          .read(checkinRepositoryProvider)
          .upsertCheckin(
            date: today,
            blocker: _selectedBlocker,
            note: _noteController.text,
          );
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.checkinSavedToast)));
        await Navigator.of(context).maybePop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prioritiesAsync = ref.watch(todayPrioritiesStreamProvider);
    final checkinAsync = ref.watch(todayCheckinStreamProvider);

    final existing = checkinAsync.asData?.value;
    if (!_hydrated && existing != null) {
      _hydrated = true;
      _selectedBlocker = existing.blocker;
      _noteController.text = existing.note ?? '';
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkinTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Text(l10n.top3Title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              prioritiesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (Object e, StackTrace _) => Text('$e'),
                data: (List<DailyPriority> items) {
                  if (items.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l10n.top3Empty),
                      ),
                    );
                  }
                  return Card(
                    child: Column(
                      children: items
                          .map(
                            (DailyPriority p) => CheckboxListTile(
                              value: p.done,
                              title: Text(p.title),
                              onChanged: (bool? v) => ref
                                  .read(checkinRepositoryProvider)
                                  .togglePriorityDone(p.id, v ?? false),
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                l10n.checkinBlockerLabel,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CheckinBlocker.values.map((CheckinBlocker b) {
                  final selected = _selectedBlocker == b;
                  return ChoiceChip(
                    label: Text(localizedBlockerLabel(l10n, b)),
                    selected: selected,
                    onSelected: (bool v) =>
                        setState(() => _selectedBlocker = v ? b : null),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _noteController,
                maxLength: CheckinInsightsCalculator.maxNoteLength,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.checkinNoteLabel,
                  errorText: _noteError,
                ),
                onChanged: (_) {
                  if (_noteError != null) setState(() => _noteError = null);
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.checkinSaveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
