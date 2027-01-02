import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/checkin/presentation/evening_checkin_screen.dart';
import '../../features/exam/presentation/exam_mode_screen.dart';
import '../../features/focus/presentation/focus_screen.dart';
import '../../features/goals/presentation/goal_detail_screen.dart';
import '../../features/goals/presentation/goals_screen.dart';
import '../../features/habits/presentation/archived_habits_screen.dart';
import '../../features/habits/presentation/habit_detail_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/whats_new_screen.dart';
import '../../features/updater/presentation/update_diagnostics_screen.dart';
import '../../features/stats/presentation/calendar_screen.dart';
import '../../features/stats/presentation/stats_screen.dart';
import '../../features/today/presentation/today_screen.dart';
import '../widgets/app_shell.dart';

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  final router = GoRouter(
    initialLocation: '/today',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) => AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/today',
                builder: (BuildContext context, GoRouterState state) =>
                    const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/stats',
                builder: (BuildContext context, GoRouterState state) =>
                    const StatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/calendar',
                builder: (BuildContext context, GoRouterState state) =>
                    const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                builder: (BuildContext context, GoRouterState state) =>
                    const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/focus',
        builder: (BuildContext context, GoRouterState state) {
          final habitId = state.uri.queryParameters['habitId'];
          final targetHabitId = state.uri.queryParameters['targetHabitId'];
          final minutesRaw = state.uri.queryParameters['minutes'];
          final minutes = minutesRaw != null ? int.tryParse(minutesRaw) : null;
          final autoStart = state.uri.queryParameters['autoStart'] == '1';
          return FocusScreen(
            initialHabitId: habitId,
            targetHabitId: targetHabitId,
            initialMinutes: minutes,
            autoStart: autoStart,
          );
        },
      ),
      GoRoute(
        path: '/checkin',
        builder: (BuildContext context, GoRouterState state) =>
            const EveningCheckinScreen(),
      ),
      GoRoute(
        path: '/exam-mode',
        builder: (BuildContext context, GoRouterState state) =>
            const ExamModeScreen(),
      ),
      GoRoute(
        path: '/goals',
        builder: (BuildContext context, GoRouterState state) =>
            const GoalsScreen(),
      ),
      GoRoute(
        path: '/goals/:id',
        builder: (BuildContext context, GoRouterState state) =>
            GoalDetailScreen(goalId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (BuildContext context, GoRouterState state) =>
            const OnboardingScreen(),
      ),
      GoRoute(
        path: '/habits/:id',
        builder: (BuildContext context, GoRouterState state) =>
            HabitDetailScreen(habitId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/settings/archived',
        builder: (BuildContext context, GoRouterState state) =>
            const ArchivedHabitsScreen(),
      ),
      GoRoute(
        path: '/settings/whats-new',
        builder: (BuildContext context, GoRouterState state) =>
            const WhatsNewScreen(),
      ),
      GoRoute(
        path: '/settings/update-diagnostics',
        builder: (BuildContext context, GoRouterState state) =>
            const UpdateDiagnosticsScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
