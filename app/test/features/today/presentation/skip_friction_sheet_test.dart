import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/settings/data/settings_repository.dart';
import 'package:consistently/features/settings/presentation/settings_screen.dart';
import 'package:consistently/features/today/presentation/skip_friction_sheet.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Skip friction sheet shows fallback copy when no identity statement is set',
    (WidgetTester tester) async {
      SkipFrictionChoice? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () async {
                  result = await showSkipFrictionSheet(
                    context,
                    habitName: 'Reading',
                    identityStatement: null,
                    canUseHardDay: true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(
        find.text('Every small rep is a vote for the person you are becoming.'),
        findsOneWidget,
      );
      expect(find.text('Do 2 min instead'), findsOneWidget);
      expect(find.text('Use Hard Day target'), findsOneWidget);
      expect(find.text('Skip for today'), findsOneWidget);

      await tester.tap(find.text('Do 2 min instead'));
      await tester.pumpAndSettle();
      expect(result, SkipFrictionChoice.doTwoMin);
    },
  );

  testWidgets(
    'Skip friction sheet shows identity statement and handles Hard Day + Skip actions',
    (WidgetTester tester) async {
      SkipFrictionChoice? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () async {
                  result = await showSkipFrictionSheet(
                    context,
                    habitName: 'Coding',
                    identityStatement: 'I am becoming someone who codes daily.',
                    canUseHardDay: true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        find.text('I am becoming someone who codes daily.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Use Hard Day target'));
      await tester.pumpAndSettle();
      expect(result, SkipFrictionChoice.useHardDay);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip for today'));
      await tester.pumpAndSettle();
      expect(result, SkipFrictionChoice.skipToday);
    },
  );

  testWidgets(
    'Identity statement dialog in Settings saves and disposes controller cleanly',
    (WidgetTester tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final settingsRepo = DriftSettingsRepository(db);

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

      await tester.tap(find.text('Identity statement'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'I am becoming someone who trains every morning.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        await settingsRepo.getValue(SettingKeys.identityStatement),
        'I am becoming someone who trains every morning.',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
      await db.close();
    },
  );
}
