import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/habits/data/habit_repository.dart';
import 'package:consistently/features/habits/domain/habit_enums.dart';
import 'package:consistently/features/habits/presentation/habit_form_modal.dart';
import 'package:consistently/features/onboarding/presentation/onboarding_screen.dart';
import 'package:consistently/features/settings/data/settings_repository.dart';
import 'package:consistently/features/settings/domain/workspace_modules.dart';
import 'package:consistently/features/settings/presentation/settings_screen.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/features/today/presentation/today_screen.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WorkspaceModules policy', () {
    test('fresh install defaults minimalModeEnabled to true', () {
      final modules = WorkspaceModules.fromSettings(
        settings: const <String, String>{},
        hasExistingUserData: false,
        today: '2026-12-30',
      );
      expect(modules.minimalModeEnabled, isTrue);
      expect(modules.showGoalsCard, isFalse);
      expect(modules.showTop3Card, isFalse);
      expect(modules.showEveningCheckin, isFalse);
      expect(modules.showMoodChip, isFalse);
      expect(modules.showExamMode, isFalse);
      expect(modules.showUnlockModulesPrompt, isFalse);
    });

    test('existing user upgrade defaults minimalModeEnabled to false', () {
      final fromHabits = WorkspaceModules.fromSettings(
        settings: const <String, String>{},
        hasExistingUserData: true,
        today: '2026-12-30',
      );
      expect(fromHabits.minimalModeEnabled, isFalse);
      expect(fromHabits.showGoalsCard, isTrue);
      expect(fromHabits.showTop3Card, isTrue);
      expect(fromHabits.showEveningCheckin, isTrue);
      expect(fromHabits.showMoodChip, isTrue);
      expect(fromHabits.showExamMode, isTrue);

      final fromOnboarding = WorkspaceModules.fromSettings(
        settings: const <String, String>{
          SettingKeys.onboardingComplete: 'true',
        },
        hasExistingUserData: false,
        today: '2026-12-30',
      );
      expect(fromOnboarding.minimalModeEnabled, isFalse);
    });

    test('unlock modules prompt appears on or after Day 7', () {
      final day6 = WorkspaceModules.fromSettings(
        settings: const <String, String>{
          SettingKeys.minimalModeEnabled: 'true',
          SettingKeys.firstLaunchDate: '2026-12-24',
        },
        hasExistingUserData: true,
        today: '2026-12-30',
      );
      expect(day6.daysSinceFirstLaunch, 6);
      expect(day6.showUnlockModulesPrompt, isFalse);

      final day7 = WorkspaceModules.fromSettings(
        settings: const <String, String>{
          SettingKeys.minimalModeEnabled: 'true',
          SettingKeys.firstLaunchDate: '2026-12-23',
        },
        hasExistingUserData: true,
        today: '2026-12-30',
      );
      expect(day7.daysSinceFirstLaunch, 7);
      expect(day7.showUnlockModulesPrompt, isTrue);
    });

    test('shouldShowKeystoneTip enforces 3+ habits within first 7 days', () {
      expect(
        WorkspaceModules.shouldShowKeystoneTip(
          activeHabitCount: 2,
          daysSinceFirstLaunch: 0,
        ),
        isFalse,
      );
      expect(
        WorkspaceModules.shouldShowKeystoneTip(
          activeHabitCount: 3,
          daysSinceFirstLaunch: 6,
        ),
        isTrue,
      );
      expect(
        WorkspaceModules.shouldShowKeystoneTip(
          activeHabitCount: 3,
          daysSinceFirstLaunch: 7,
        ),
        isFalse,
      );
    });
  });

  group('Minimal mode & onboarding widgets', () {
    testWidgets('Settings toggles Minimal Mode and reveals module switches', (
      WidgetTester tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        ProviderScope(
          overrides: <dynamic>[
            appDatabaseProvider.overrideWithValue(db),
            todayDateProvider.overrideWithValue('2026-12-30'),
          ].cast(),
          child: MaterialApp(
            theme: AppTheme.dark,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Workspace / Modules'), findsOneWidget);
      expect(find.text('Minimal mode'), findsOneWidget);
      expect(find.text('Goals card on Today'), findsNothing);

      await tester.tap(find.text('Minimal mode'));
      await tester.pumpAndSettle();

      expect(find.text('Goals card on Today'), findsOneWidget);
      expect(find.text('Top 3 Priorities'), findsOneWidget);
      expect(find.text('Evening Check-in'), findsOneWidget);
      expect(find.text('Mood & Energy'), findsOneWidget);
      expect(find.text('Exam Mode'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    });

    testWidgets(
      'Today shows unlock card after Day 7 when Minimal Mode is enabled',
      (WidgetTester tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final settingsRepo = DriftSettingsRepository(db);
        await settingsRepo.setValue(SettingKeys.minimalModeEnabled, 'true');
        await settingsRepo.setValue(SettingKeys.firstLaunchDate, '2026-12-20');

        await tester.pumpWidget(
          ProviderScope(
            overrides: <dynamic>[
              appDatabaseProvider.overrideWithValue(db),
              todayDateProvider.overrideWithValue('2026-12-30'),
            ].cast(),
            child: MaterialApp(
              theme: AppTheme.dark,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const TodayScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Focus session'), findsOneWidget);
        expect(find.byTooltip('Goals'), findsNothing);
        expect(find.byTooltip('Exam mode'), findsNothing);
        expect(find.byTooltip('Evening check-in'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('Ready for more modules?'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Ready for more modules?'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 1));
        await db.close();
      },
    );

    testWidgets(
      'Onboarding shows calm non-blocking tip when selecting a 4th habit',
      (WidgetTester tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await tester.pumpWidget(
          ProviderScope(
            overrides: <dynamic>[
              appDatabaseProvider.overrideWithValue(db),
              todayDateProvider.overrideWithValue('2026-12-30'),
            ].cast(),
            child: MaterialApp(
              theme: AppTheme.dark,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Code practice'));
        await tester.tap(find.text('Study'));
        await tester.tap(find.text('Gym'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Starting with 3 habits triples your chance of reaching Day 21',
          ),
          findsNothing,
        );

        await tester.tap(find.text('Read'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Starting with 3 habits triples your chance of reaching Day 21',
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 1));
        await db.close();
      },
    );

    testWidgets(
      'HabitFormModal shows non-blocking 4th-habit tip during first 7 days',
      (WidgetTester tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        final habitRepo = DriftHabitRepository(db);
        final settingsRepo = DriftSettingsRepository(db);
        await settingsRepo.setValue(SettingKeys.firstLaunchDate, '2026-12-28');
        for (final name in <String>['Code', 'Study', 'Gym']) {
          await habitRepo.create(
            NewHabitInput(
              name: name,
              icon: 'code',
              color: '#34D399',
              type: HabitType.yesNo,
              scheduleType: ScheduleType.daily,
            ),
            now: DateTime(2026, 12, 28),
          );
        }

        await tester.pumpWidget(
          ProviderScope(
            overrides: <dynamic>[
              appDatabaseProvider.overrideWithValue(db),
              todayDateProvider.overrideWithValue('2026-12-30'),
            ].cast(),
            child: MaterialApp(
              theme: AppTheme.dark,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const Scaffold(body: HabitFormView()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Starting with 3 habits triples your chance of reaching Day 21',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Proceed anyway'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Starting with 3 habits triples your chance of reaching Day 21',
          ),
          findsNothing,
        );

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 1));
        await db.close();
      },
    );
  });
}
