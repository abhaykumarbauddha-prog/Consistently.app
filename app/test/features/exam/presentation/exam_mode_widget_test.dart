import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/exam/data/exam_mode_repository.dart';
import 'package:consistently/features/exam/presentation/widgets/exam_mode_banner.dart';
import 'package:consistently/features/today/presentation/today_controller.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ExamModeBanner shows countdown and clears on End early', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = DriftExamModeRepository(db);
    await repo.activate(
      name: 'Finals',
      startDate: '2026-12-22',
      examDate: '2026-12-29',
      keepActiveHabitIds: const <String>{},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          todayDateProvider.overrideWithValue('2026-12-22'),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: ExamModeBanner()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7 days to Finals'), findsOneWidget);
    await tester.tap(find.text('End early'));
    await tester.pumpAndSettle();
    expect(find.text('7 days to Finals'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
