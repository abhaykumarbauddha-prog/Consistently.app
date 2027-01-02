import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/locale_provider.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/telemetry/presentation/telemetry_controller.dart';
import 'l10n/generated/app_localizations.dart';

class ConsistentlyApp extends ConsumerStatefulWidget {
  const ConsistentlyApp({super.key});

  @override
  ConsumerState<ConsistentlyApp> createState() => _ConsistentlyAppState();
}

class _ConsistentlyAppState extends ConsumerState<ConsistentlyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref.read(telemetryControllerProvider.notifier).sendHeartbeatIfDue(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    // Keep opt-in telemetry hydrated from launch (zero network calls when OFF).
    ref.watch(telemetryControllerProvider);

    return MaterialApp.router(
      title: 'Consistently',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}
