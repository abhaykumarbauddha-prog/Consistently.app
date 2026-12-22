import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens a calm modal sheet to log mood (1–5) and energy (1–5) for [date].
/// Uses icons + text labels + semantics (never relies on color/emoji alone).
Future<void> showMoodEnergySheet(
  BuildContext context, {
  required String date,
  int initialMood = 3,
  int initialEnergy = 3,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (BuildContext ctx) => _MoodEnergySheet(
      date: date,
      initialMood: initialMood,
      initialEnergy: initialEnergy,
    ),
  );
}

class _MoodEnergySheet extends ConsumerStatefulWidget {
  const _MoodEnergySheet({
    required this.date,
    required this.initialMood,
    required this.initialEnergy,
  });

  final String date;
  final int initialMood;
  final int initialEnergy;

  @override
  ConsumerState<_MoodEnergySheet> createState() => _MoodEnergySheetState();
}

class _MoodEnergySheetState extends ConsumerState<_MoodEnergySheet> {
  late int _mood;
  late int _energy;
  bool _saving = false;

  static const List<IconData> _moodIcons = <IconData>[
    Icons.sentiment_very_dissatisfied_rounded,
    Icons.sentiment_dissatisfied_rounded,
    Icons.sentiment_neutral_rounded,
    Icons.sentiment_satisfied_rounded,
    Icons.sentiment_very_satisfied_rounded,
  ];

  static const List<IconData> _energyIcons = <IconData>[
    Icons.battery_0_bar_rounded,
    Icons.battery_2_bar_rounded,
    Icons.battery_4_bar_rounded,
    Icons.battery_5_bar_rounded,
    Icons.battery_full_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _mood = widget.initialMood.clamp(1, 5);
    _energy = widget.initialEnergy.clamp(1, 5);
  }

  String _scaleLabel(AppLocalizations l10n, int value) {
    return switch (value) {
      1 => l10n.moodScale1,
      2 => l10n.moodScale2,
      3 => l10n.moodScale3,
      4 => l10n.moodScale4,
      _ => l10n.moodScale5,
    };
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(moodRepositoryProvider)
          .upsert(date: widget.date, mood: _mood, energy: _energy);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildRow({
    required BuildContext context,
    required String groupLabel,
    required int selected,
    required List<IconData> icons,
    required ValueChanged<int> onChanged,
  }) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(groupLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List<Widget>.generate(5, (int i) {
            final value = i + 1;
            final label = _scaleLabel(l10n, value);
            final isSelected = selected == value;
            return Semantics(
              selected: isSelected,
              label: '$groupLabel: $label ($value/5)',
              child: ChoiceChip(
                selected: isSelected,
                avatar: Icon(icons[i], size: 18),
                label: Text('$value · $label'),
                onSelected: (_) => onChanged(value),
              ),
            );
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '${l10n.moodSheetTitle} · ${widget.date}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildRow(
            context: context,
            groupLabel: l10n.moodLabel,
            selected: _mood,
            icons: _moodIcons,
            onChanged: (int v) => setState(() => _mood = v),
          ),
          const SizedBox(height: 16),
          _buildRow(
            context: context,
            groupLabel: l10n.energyLabel,
            selected: _energy,
            icons: _energyIcons,
            onChanged: (int v) => setState(() => _energy = v),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.moodPrivacyNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.moodSaveButton),
          ),
        ],
      ),
    );
  }
}
