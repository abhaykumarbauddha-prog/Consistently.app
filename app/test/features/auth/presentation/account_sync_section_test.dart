import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/auth/domain/auth_models.dart';
import 'package:consistently/features/auth/presentation/account_sync_section.dart';
import 'package:consistently/features/auth/presentation/auth_providers.dart';
import 'package:consistently/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hides all auth UI when ENABLE_CLOUD_SYNC=false', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          cloudSyncEnabledProvider.overrideWithValue(false),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AccountSyncSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account & sync'), findsNothing);
    expect(find.text('Google'), findsNothing);
    expect(find.text('Apple'), findsNothing);
  });

  testWidgets('shows Apple alongside Google on iOS when enabled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          cloudSyncEnabledProvider.overrideWithValue(true),
          authTargetOsProvider.overrideWithValue(AuthTargetOs.ios),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AccountSyncSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account & sync'), findsOneWidget);
    expect(find.text('Email code'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
  });
}
