import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/checkin/presentation/evening_checkin_screen.dart';
import 'package:consistently/features/checkin/presentation/widgets/daily_top3_card.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-22';

  testWidgets('DailyTop3Card adds, toggles, and caps at 3 priorities', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          todayDateProvider.overrideWithValue(today),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: DailyTop3Card()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final title in <String>['One', 'Two', 'Three']) {
      await tester.enterText(find.byType(TextField), title);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    expect(find.text('3/3 priorities added for today.'), findsOneWidget);
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('Three'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('Daily Top 3 (1/3)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('EveningCheckinScreen saves blocker and note', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          todayDateProvider.overrideWithValue(today),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const EveningCheckinScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tired'));
    await tester.enterText(find.byType(TextField), 'Slept late');
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.eveningCheckins).get();
    expect(rows.single.note, 'Slept late');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
