import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/onboarding/presentation/onboarding_screen.dart';
import 'package:consistently/features/settings/data/settings_repository.dart';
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
    'Onboarding renders in English and Hindi with 200% text scaling',
    (WidgetTester tester) async {
      for (final locale in const <Locale>[Locale('en'), Locale('hi')]) {
        final db = AppDatabase(NativeDatabase.memory());

        await tester.pumpWidget(
          ProviderScope(
            overrides: <dynamic>[
              appDatabaseProvider.overrideWithValue(db),
            ].cast(),
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: child!,
              ),
              home: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        if (locale.languageCode == 'en') {
          expect(
            find.text('Fix your routine, one day at a time'),
            findsOneWidget,
          );
        } else {
          expect(
            find.text('अपनी दिनचर्या सुधारें, एक दिन में एक कदम'),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 1));
        await db.close();
      }
    },
  );

  testWidgets(
    'Onboarding lets user pick starter habit and persists completion',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final settingsRepo = DriftSettingsRepository(db);

      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: <RouteBase>[
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const OnboardingScreen(),
          ),
          GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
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

      // Screen 1 -> Screen 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gym'));
      await tester.pumpAndSettle();

      // Screen 2 -> Screen 3 -> Finish
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(
        await settingsRepo.getValue(SettingKeys.onboardingComplete),
        'true',
      );
      final habits = await db.select(db.habits).get();
      expect(habits.map((Habit h) => h.name), contains('Gym'));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      router.dispose();
      await db.close();
    },
  );

  testWidgets('TodayScreen has no overflow at 200% text scaling', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;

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
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: const TodayScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
