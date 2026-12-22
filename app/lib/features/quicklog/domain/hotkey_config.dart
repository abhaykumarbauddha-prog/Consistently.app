/// Pure-Dart representation and validator for the configurable desktop
/// quick-add global hotkey.
class QuickAddHotkeyOption {
  const QuickAddHotkeyOption({
    required this.id,
    required this.labelMac,
    required this.labelOther,
    required this.keyLetter,
    this.useAlt = false,
  });

  final String id;
  final String labelMac;
  final String labelOther;
  final String keyLetter;
  final bool useAlt;

  static const QuickAddHotkeyOption defaultOption = QuickAddHotkeyOption(
    id: 'shift_k',
    labelMac: 'Cmd + Shift + K',
    labelOther: 'Ctrl + Shift + K',
    keyLetter: 'K',
  );

  static const List<QuickAddHotkeyOption> presets = <QuickAddHotkeyOption>[
    defaultOption,
    QuickAddHotkeyOption(
      id: 'shift_l',
      labelMac: 'Cmd + Shift + L',
      labelOther: 'Ctrl + Shift + L',
      keyLetter: 'L',
    ),
    QuickAddHotkeyOption(
      id: 'alt_c',
      labelMac: 'Cmd + Option + C',
      labelOther: 'Ctrl + Alt + C',
      keyLetter: 'C',
      useAlt: true,
    ),
    QuickAddHotkeyOption(
      id: 'shift_h',
      labelMac: 'Cmd + Shift + H',
      labelOther: 'Ctrl + Shift + H',
      keyLetter: 'H',
    ),
  ];

  static QuickAddHotkeyOption fromId(String? id) {
    return presets.firstWhere(
      (QuickAddHotkeyOption opt) => opt.id == id,
      orElse: () => defaultOption,
    );
  }

  /// Validates a raw hotkey string against empty values and common OS conflicts.
  static String? validateCustomShortcut(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase().replaceAll(' ', '');
    if (normalized.isEmpty) return 'Hotkey cannot be empty.';

    const reserved = <String>{
      'CMD+Q',
      'CMD+W',
      'CMD+C',
      'CMD+V',
      'CMD+X',
      'CMD+Z',
      'CMD+TAB',
      'CTRL+Q',
      'CTRL+W',
      'CTRL+C',
      'CTRL+V',
      'CTRL+X',
      'CTRL+Z',
      'ALT+TAB',
      'ALT+F4',
    };
    if (reserved.contains(normalized)) {
      return 'That shortcut conflicts with a system shortcut.';
    }
    return null;
  }
}
