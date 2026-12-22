import 'package:consistently/features/quicklog/domain/hotkey_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuickAddHotkeyOption', () {
    test('defaults to conflict-safe Cmd/Ctrl+Shift+K and resolves presets', () {
      expect(QuickAddHotkeyOption.fromId(null).id, 'shift_k');
      expect(QuickAddHotkeyOption.fromId('unknown').id, 'shift_k');
      expect(QuickAddHotkeyOption.fromId('alt_c').useAlt, isTrue);
      expect(QuickAddHotkeyOption.fromId('shift_l').keyLetter, 'L');
    });

    test('rejects empty and reserved OS shortcuts', () {
      expect(QuickAddHotkeyOption.validateCustomShortcut(''), isNotNull);
      expect(QuickAddHotkeyOption.validateCustomShortcut('Cmd+Q'), isNotNull);
      expect(QuickAddHotkeyOption.validateCustomShortcut('Ctrl+C'), isNotNull);
      expect(QuickAddHotkeyOption.validateCustomShortcut('Alt+Tab'), isNotNull);
      expect(
        QuickAddHotkeyOption.validateCustomShortcut('Cmd+Shift+K'),
        isNull,
      );
    });
  });
}
