import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_colors.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/stats/domain/streak_engine.dart';
import 'package:consistently/features/stats/domain/streak_models.dart';
import 'package:consistently/features/stats/presentation/calendar_screen.dart';
import 'package:consistently/features/stats/presentation/stats_screen.dart';
import 'package:consistently/features/stats/presentation/widgets/heatmap_grid.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-20';

  testWidgets(
    'HeatmapGrid distinguishes done, missed, and unscheduled colors',
    (WidgetTester tester) async {
      const days = <HeatmapDay>[
        HeatmapDay(date: '2026-12-18', level: 4, outcome: DayOutcome.done),
        HeatmapDay(date: '2026-12-19', level: 0, outcome: DayOutcome.missed),
        HeatmapDay(
          date: '2026-12-20',
          level: 0,
          outcome: DayOutcome.unscheduled,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: HeatmapGrid(days: days, tinyDates: <String>{'2026-12-18'}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tooltip = tester.widget<Tooltip>(
        find.ancestor(
          of: find.byKey(const ValueKey<String>('heatmap-2026-12-18')),
          matching: find.byType(Tooltip),
        ),
      );
      expect(tooltip.message, contains('Done (hard day)'));

      final doneBox = tester.widget<Container>(
        find.byKey(const ValueKey<String>('heatmap-2026-12-18')),
      );
      final missedBox = tester.widget<Container>(
        find.byKey(const ValueKey<String>('heatmap-2026-12-19')),
      );
      final unscheduledBox = tester.widget<Container>(
        find.byKey(const ValueKey<String>('heatmap-2026-12-20')),
      );

      final doneColor = (doneBox.decoration! as BoxDecoration).color;
      final missedColor = (missedBox.decoration! as BoxDecoration).color;
      final unscheduledColor =
          (unscheduledBox.decoration! as BoxDecoration).color;

      expect(doneColor, HeatmapColors.dark.level4);
      expect(missedColor, HeatmapColors.dark.missed);
      expect(unscheduledColor, HeatmapColors.dark.unscheduled);
      expect(missedColor, isNot(equals(unscheduledColor)));
    },
  );

  testWidgets('StatsScreen has no overflow at 360px and 1200px', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final habitRepo = DriftHabitRepository(db);
    await habitRepo.create(
      const NewHabitInput(
        name: 'Code practice',
        icon: 'code',
        color: '#34D399',
        type: HabitType.timed,
        targetValue: 60,
        scheduleType: ScheduleType.daily,
      ),
      now: DateTime(2026, 12, 15),
    );

    for (final width in <double>[360, 1200]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;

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
            home: const StatsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('90-day heatmap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });

  testWidgets(
    'CalendarScreen renders cleanly at 360px/1200px and editing past day updates streak',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final habitRepo = DriftHabitRepository(db);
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

      for (final width in <double>[360, 1200]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: <dynamic>[
              appDatabaseProvider.overrideWithValue(db),
              todayDateProvider.overrideWithValue(today),
            ].cast(),
            child: MaterialApp(
              theme: AppTheme.dark,
              home: const CalendarScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('December 2026'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Edit past day 2026-12-19 to Done via the day detail sheet.
      await tester.tap(
        find.byKey(const ValueKey<String>('calendar-day-2026-12-19')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gym'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Verify streak recalculated from real logs is now 1 (12-19 done, 12-20 pending).
      final logs = await db.select(db.habitLogs).get();
      final entries = logs
          .map(
            (HabitLog l) =>
                HabitLogEntry(date: l.date, status: l.status, value: l.value),
          )
          .toList();
      final stats = StreakEngine.compute(
        HabitScheduleInput(
          id: habit.id,
          scheduleType: habit.scheduleType,
          createdDate: '2026-12-18',
        ),
        entries,
        today: today,
      );
      expect(stats.currentStreak, 1);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    },
  );
}
