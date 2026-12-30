import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/focus/data/focus_repository.dart';
import 'package:consistently/features/focus/domain/focus_enums.dart';
import 'package:consistently/features/focus/presentation/focus_screen.dart';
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
import 'package:go_router/go_router.dart';

void main() {
  testWidgets(
    'Start 2 min hands off to FocusScreen with 120s session linked to timed habit',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final habitRepo = DriftHabitRepository(db);
      final habit = await habitRepo.create(
        const NewHabitInput(
          name: 'Code practice',
          icon: 'code',
          color: '#34D399',
          type: HabitType.timed,
          targetValue: 60,
          scheduleType: ScheduleType.daily,
        ),
        now: DateTime(2026, 12, 18),
      );

      final router = GoRouter(
        initialLocation: '/today',
        routes: <RouteBase>[
          GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
          GoRoute(
            path: '/focus',
            builder: (BuildContext context, GoRouterState state) => FocusScreen(
              initialHabitId: state.uri.queryParameters['habitId'],
              targetHabitId: state.uri.queryParameters['targetHabitId'],
              initialMinutes: int.tryParse(
                state.uri.queryParameters['minutes'] ?? '',
              ),
              autoStart: state.uri.queryParameters['autoStart'] == '1',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <dynamic>[
            appDatabaseProvider.overrideWithValue(db),
            todayDateProvider.overrideWithValue('2026-12-20'),
          ].cast(),
          child: MaterialApp.router(
            theme: AppTheme.dark,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Rescue banner appears because yesterday was missed.
      expect(
        find.text("Yesterday slipped. Don't make it two."),
        findsOneWidget,
      );
      expect(find.text('Do full habit'), findsOneWidget);
      expect(find.text('Hard Day win'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byTooltip('Quick actions'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Quick actions'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start 2 min'));
      await tester.pumpAndSettle();

      final sessions = await db.select(db.focusSessions).get();
      expect(sessions, hasLength(1));
      expect(sessions.single.habitId, habit.id);
      expect(sessions.single.plannedSeconds, 120);
      expect(sessions.single.status, FocusSessionStatus.running);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      router.dispose();
      await db.close();
    },
  );

  testWidgets(
    'Completing a 2-min session credits timed habit and offers Keep going / Mark done',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final habitRepo = DriftHabitRepository(db);
      final habit = await habitRepo.create(
        const NewHabitInput(
          name: 'Reading',
          icon: 'read',
          color: '#38BDF8',
          type: HabitType.timed,
          targetValue: 30,
          scheduleType: ScheduleType.daily,
        ),
        now: DateTime(2026, 12, 18),
      );

      final focusRepo = DriftFocusRepository(
        db,
        logRepository: DriftLogRepository(db),
      );
      await focusRepo.startSession(
        habitId: habit.id,
        plannedSeconds: 120,
        localDate: '2026-12-20',
        nowUtc: DateTime.now().toUtc().subtract(const Duration(seconds: 150)),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <dynamic>[
            appDatabaseProvider.overrideWithValue(db),
            todayDateProvider.overrideWithValue('2026-12-20'),
          ].cast(),
          child: MaterialApp(
            theme: AppTheme.dark,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const FocusScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Keep going (+10 min)'), findsOneWidget);
      expect(find.text('Mark done'), findsOneWidget);

      final logs = await db.select(db.habitLogs).get();
      expect(logs, hasLength(1));
      expect(logs.single.value, 2);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    },
  );
}
