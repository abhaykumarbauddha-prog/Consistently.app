import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/features/today/presentation/today_screen.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-22';

  Widget buildApp(AppDatabase db) => ProviderScope(
    overrides: <dynamic>[
      appDatabaseProvider.overrideWithValue(db),
      todayDateProvider.overrideWithValue(today),
    ].cast(),
    child: MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const TodayScreen(),
    ),
  );

  testWidgets('displays cue subtitle and shows why sheet once per day', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftHabitRepository(db).create(
      const NewHabitInput(
        name: 'Read',
        icon: 'read',
        color: '#38BDF8',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
        cueText: 'After dinner, at my desk',
        whyNote: 'Stay sharp every day',
      ),
      now: DateTime.utc(2026, 12, 20),
    );

    await tester.pumpWidget(buildApp(db));
    await tester.pumpAndSettle();

    expect(find.text('After dinner, at my desk'), findsOneWidget);

    // 1st Skip -> passes through friction wall, then shows why sheet; tap "I'll do it".
    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for today'));
    await tester.pumpAndSettle();

    expect(find.text('Before you skip'), findsOneWidget);
    expect(find.text('Stay sharp every day'), findsOneWidget);
    await tester.tap(find.text("I'll do it"));
    await tester.pumpAndSettle();
    expect(await db.select(db.habitLogs).get(), isEmpty);

    // 2nd Skip same day -> friction wall shown, why sheet NOT shown again.
    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for today'));
    await tester.pumpAndSettle();
    expect(find.text('Before you skip'), findsNothing);
    final logs = await db.select(db.habitLogs).get();
    expect(logs.single.status, HabitLogStatus.skipped);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('Skip anyway skips after showing why sheet', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftHabitRepository(db).create(
      const NewHabitInput(
        name: 'Stretch',
        icon: 'gym',
        color: '#FB923C',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
        whyNote: 'Keep back pain away',
      ),
      now: DateTime.utc(2026, 12, 20),
    );

    await tester.pumpWidget(buildApp(db));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for today'));
    await tester.pumpAndSettle();
    expect(find.text('Keep back pain away'), findsOneWidget);

    await tester.tap(find.text('Skip anyway'));
    await tester.pumpAndSettle();
    final logs = await db.select(db.habitLogs).get();
    expect(logs.single.status, HabitLogStatus.skipped);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets('habit without why_note skips directly with no sheet', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await DriftHabitRepository(db).create(
      const NewHabitInput(
        name: 'Water',
        icon: 'check',
        color: '#34D399',
        type: HabitType.yesNo,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime.utc(2026, 12, 20),
    );

    await tester.pumpWidget(buildApp(db));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Quick actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for today'));
    await tester.pumpAndSettle();

    expect(find.text('Before you skip'), findsNothing);
    final logs = await db.select(db.habitLogs).get();
    expect(logs.single.status, HabitLogStatus.skipped);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
