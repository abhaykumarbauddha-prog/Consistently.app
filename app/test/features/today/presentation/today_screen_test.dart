import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/data/log_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/features/today/presentation/today_screen.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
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

  Widget buildSubject() {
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
        home: const TodayScreen(),
      ),
    );
  }

  testWidgets('empty state shows 3 starter habits and tapping creates one', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Start with one habit'), findsOneWidget);
    expect(find.text('Code practice'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);

    await tester.tap(find.text('Gym'));
    await tester.pumpAndSettle();

    expect(find.text('Start with one habit'), findsNothing);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('toggling a yes_no habit updates completion percentage', (
    WidgetTester tester,
  ) async {
    await habitRepo.create(
      const NewHabitInput(
        name: 'Gym',
        icon: 'gym',
        color: '#FB923C',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 20),
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);

    await tester.tap(find.text('Gym'));
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('shows bounce-back banner when yesterday was missed', (
    WidgetTester tester,
  ) async {
    await habitRepo.create(
      const NewHabitInput(
        name: 'Read',
        icon: 'read',
        color: '#38BDF8',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 18),
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.text('Bounce back — never miss twice'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('freeze action shows disabled monthly limit message at 2/2', (
    WidgetTester tester,
  ) async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Code',
        icon: 'code',
        color: '#34D399',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 1),
    );
    await logRepo.setLog(
      habitId: habit.id,
      date: '2026-12-05',
      status: HabitLogStatus.frozen,
    );
    await logRepo.setLog(
      habitId: habit.id,
      date: '2026-12-10',
      status: HabitLogStatus.frozen,
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();

    expect(find.text('2/2 freezes used this month'), findsOneWidget);
    expect(
      find.text('Monthly freeze limit reached (2/2 used this month).'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('saving note dialog disposes cleanly without assertion error', (
    WidgetTester tester,
  ) async {
    final habit = await habitRepo.create(
      const NewHabitInput(
        name: 'Journal',
        icon: 'read',
        color: '#38BDF8',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 20),
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Good progress today',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final logs = await logRepo.getLogsInRange(
      habitId: habit.id,
      startDate: today,
      endDate: today,
    );
    expect(logs.single.note, 'Good progress today');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets(
    'saving number input dialog disposes cleanly without assertion error',
    (WidgetTester tester) async {
      await habitRepo.create(
        const NewHabitInput(
          name: 'Water',
          icon: 'water',
          color: '#38BDF8',
          type: HabitType.count,
          targetValue: 8,
          scheduleType: ScheduleType.daily,
        ),
        now: DateTime(2026, 12, 20),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text('0/8'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '5',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('5/8'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    },
  );
}
