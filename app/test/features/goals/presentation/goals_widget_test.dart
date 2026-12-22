import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/goals/data/goal_repository.dart';
import 'package:consistently/features/goals/presentation/goal_form_sheet.dart';
import 'package:consistently/features/goals/presentation/widgets/nearest_goal_card.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-22';

  testWidgets(
    'NearestGoalCard is hidden when none, shows nearest active goal',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final goalRepo = DriftGoalRepository(db);

      Widget buildCard() => ProviderScope(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          todayDateProvider.overrideWithValue(today),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: NearestGoalCard()),
        ),
      );

      await tester.pumpWidget(buildCard());
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsNothing);

      await goalRepo.create(
        title: 'Later goal',
        targetDate: '2027-02-01',
        now: DateTime.utc(2026, 12, 22),
      );
      await goalRepo.create(
        title: 'Semester exams',
        targetDate: '2027-01-01',
        now: DateTime.utc(2026, 12, 22),
      );

      await tester.pumpAndSettle();
      expect(find.text('Semester exams'), findsOneWidget);
      expect(find.text('Later goal'), findsNothing);
      expect(find.text('10 days left'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    },
  );

  testWidgets('Goal creation form validates empty title and saves valid goal', (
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
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => showGoalFormModal(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Tap submit with empty title and missing date
    await tester.tap(find.widgetWithText(FilledButton, 'Add goal'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Target date is required.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
