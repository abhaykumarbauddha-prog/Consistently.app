/// Pure-Dart representation of a desktop tray menu entry.
class TrayHabitSummary {
  const TrayHabitSummary({
    required this.id,
    required this.name,
    required this.isDoneToday,
  });

  final String id;
  final String name;
  final bool isDoneToday;
}

class TrayMenuEntry {
  const TrayMenuEntry({
    required this.key,
    required this.label,
    this.disabled = false,
    this.isSeparator = false,
  });

  const TrayMenuEntry.separator()
    : key = '_sep',
      label = '',
      disabled = true,
      isSeparator = true;

  final String key;
  final String label;
  final bool disabled;
  final bool isSeparator;
}

/// Pure-Dart builder for today's remaining habits tray menu.
abstract final class DesktopTrayMenuBuilder {
  static const String habitKeyPrefix = 'habit:';
  static const String keyShowWindow = 'show_window';
  static const String keyQuickAdd = 'quick_add';
  static const String keyQuit = 'quit';

  static List<TrayMenuEntry> build(List<TrayHabitSummary> todayHabits) {
    final remaining = todayHabits
        .where((TrayHabitSummary h) => !h.isDoneToday)
        .toList(growable: false);

    final entries = <TrayMenuEntry>[];
    if (remaining.isEmpty) {
      entries.add(
        const TrayMenuEntry(
          key: 'all_done',
          label: 'All done for today!',
          disabled: true,
        ),
      );
    } else {
      for (final habit in remaining) {
        entries.add(
          TrayMenuEntry(
            key: '$habitKeyPrefix${habit.id}',
            label: 'Complete: ${habit.name}',
          ),
        );
      }
    }

    entries.addAll(const <TrayMenuEntry>[
      TrayMenuEntry.separator(),
      TrayMenuEntry(key: keyQuickAdd, label: 'Quick add habit'),
      TrayMenuEntry(key: keyShowWindow, label: 'Open Consistently'),
      TrayMenuEntry.separator(),
      TrayMenuEntry(key: keyQuit, label: 'Quit'),
    ]);

    return entries;
  }

  /// Extracts a habit ID from a tray menu item key, or `null` otherwise.
  static String? habitIdFromKey(String? key) {
    if (key == null || !key.startsWith(habitKeyPrefix)) return null;
    final id = key.substring(habitKeyPrefix.length);
    return id.isEmpty ? null : id;
  }
}
