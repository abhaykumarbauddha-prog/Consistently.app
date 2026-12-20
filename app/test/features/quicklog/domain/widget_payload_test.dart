import 'package:consistently/features/quicklog/domain/widget_payload.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WidgetPayload', () {
    test('round-trips today habits payload with counts', () {
      const payload = WidgetPayload(
        date: '2026-12-20',
        habits: <WidgetHabitRow>[
          WidgetHabitRow(id: 'h1', name: 'Code practice', done: true),
          WidgetHabitRow(id: 'h2', name: 'Gym', done: false),
        ],
      );

      final encoded = payload.toJsonString();
      final decoded = WidgetPayload.fromJsonString(encoded);

      expect(decoded.date, '2026-12-20');
      expect(decoded.completedCount, 1);
      expect(decoded.totalCount, 2);
      expect(decoded.habits.first.name, 'Code practice');
      expect(decoded.habits.last.done, isFalse);
    });

    test('builds and parses checkoff URIs strictly', () {
      final uri = WidgetPayload.buildCheckoffUri(
        habitId: 'habit-123',
        date: '2026-12-20',
      );
      expect(
        uri.toString(),
        'consistently://checkoff?habitId=habit-123&date=2026-12-20',
      );

      final parsed = WidgetPayload.parseCheckoffUri(uri);
      expect(parsed, (habitId: 'habit-123', date: '2026-12-20'));

      expect(
        WidgetPayload.parseCheckoffUri(Uri.parse('https://example.com')),
        isNull,
      );
      expect(
        WidgetPayload.parseCheckoffUri(Uri.parse('consistently://checkoff')),
        isNull,
      );
    });
  });
}
