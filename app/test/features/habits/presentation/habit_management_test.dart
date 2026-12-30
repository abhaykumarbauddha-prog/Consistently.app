import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/data/log_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/habits/presentation/habit_detail_screen.dart';
import 'package:consistently/features/habits/presentation/habit_form_modal.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-20';
  late AppDatabase db;
  late DriftHabitRepository habitRepo;
  late DriftLogRepository logRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    habitRepo = DriftHabitRepository(db);
    logRepo = DriftLogRepository(db);
  });

  Widget wrapModalLauncher(Habit? existing) {
    return ProviderScope(
      overrides: <dynamic>[
        appDatabaseProvider.overrideWithValue(db),
        todayDateProvider.overrideWithValue(today),
      ].cast(),
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () => showHabitFormModal(context, existing: existing),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('validates empty name, applies preset, and creates habit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(wrapModalLauncher(null));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();
    expect(find.text('Habit name is required.'), findsOneWidget);

    await tester.ensureVisible(find.text('AKTU exam prep'));
    await tester.tap(find.text('AKTU exam prep'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();

    final habits = await db.select(db.habits).get();
    expect(habits, hasLength(1));
    expect(habits.single.name, 'AKTU exam prep');
    expect(habits.single.type, HabitType.timed);
    expect(habits.single.targetValue, 90);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('edits existing habit and saves changes', (
    WidgetTester tester,
  ) async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Read',
        icon: 'read',
        color: '#818CF8',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
    );

    await tester.pumpWidget(wrapModalLauncher(habit));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Read 20 pages');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    final updated = await habitRepo.getById(habit.id);
    expect(updated?.name, 'Read 20 pages');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('archives habit while preserving history and supports delete', (
    WidgetTester tester,
  ) async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Gym',
        icon: 'gym',
        color: '#FB923C',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 18),
    );
    await logRepo.setLog(
      habitId: habit.id,
      date: '2026-12-19',
      status: HabitLogStatus.done,
    );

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
          home: HabitDetailScreen(habitId: habit.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('2026-12-19'), findsOneWidget);

    // Archive keeps history and excludes from active habits.
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    final activeAfterArchive = await (db.select(
      db.habits,
    )..where((h) => h.archived.equals(false) & h.deletedAt.isNull())).get();
    expect(activeAfterArchive, isEmpty);
    expect(find.text('Unarchive'), findsOneWidget);
    expect(find.text('2026-12-19'), findsOneWidget);

    // Delete with confirmation soft-deletes.
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete habit?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(await habitRepo.getById(habit.id), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
