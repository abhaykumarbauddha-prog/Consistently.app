import 'package:consistently/features/quicklog/domain/desktop_tray_menu_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DesktopTrayMenuBuilder', () {
    test('lists only remaining habits with deterministic keys', () {
      final entries = DesktopTrayMenuBuilder.build(const <TrayHabitSummary>[
        TrayHabitSummary(id: 'h1', name: 'Code practice', isDoneToday: false),
        TrayHabitSummary(id: 'h2', name: 'Gym', isDoneToday: true),
        TrayHabitSummary(id: 'h3', name: 'Read', isDoneToday: false),
      ]);

      expect(entries.map((TrayMenuEntry e) => e.key).toList(), <String>[
        'habit:h1',
        'habit:h3',
        '_sep',
        DesktopTrayMenuBuilder.keyQuickAdd,
        DesktopTrayMenuBuilder.keyShowWindow,
        '_sep',
        DesktopTrayMenuBuilder.keyQuit,
      ]);
      expect(DesktopTrayMenuBuilder.habitIdFromKey('habit:h1'), 'h1');
      expect(DesktopTrayMenuBuilder.habitIdFromKey('quick_add'), isNull);
    });

    test('shows disabled all-done row when every habit is complete', () {
      final entries = DesktopTrayMenuBuilder.build(const <TrayHabitSummary>[
        TrayHabitSummary(id: 'h1', name: 'Gym', isDoneToday: true),
      ]);

      expect(entries.first.label, 'All done for today!');
      expect(entries.first.disabled, isTrue);
    });
  });
}
