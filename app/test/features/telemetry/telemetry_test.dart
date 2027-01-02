import 'package:consistently/core/database/app_database.dart';
import 'package:consistently/core/database/database_providers.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:consistently/features/settings/data/settings_repository.dart';
import 'package:consistently/features/telemetry/data/anonymous_device_metadata.dart';
import 'package:consistently/features/telemetry/data/telemetry_service.dart';
import 'package:consistently/features/telemetry/domain/telemetry_models.dart';
import 'package:consistently/features/telemetry/presentation/privacy_telemetry_card.dart';
import 'package:consistently/features/telemetry/presentation/telemetry_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeMetadataProvider extends AnonymousDeviceMetadataProvider {
  @override
  Future<AnonymousDeviceMetadata> getMetadata() async {
    return const AnonymousDeviceMetadata(
      platform: 'macos',
      osVersion: 'macOS 15.2',
      deviceModel: 'MacBookAir10,1',
      appVersion: '1.0.0+1',
    );
  }
}

void main() {
  test('TelemetryService makes ZERO HTTP calls when disabled', () async {
    var requests = 0;
    final client = MockClient((http.Request req) async {
      requests++;
      return http.Response('{"ok":true}', 200);
    });
    final service = TelemetryService(
      httpClient: client,
      endpointUrl:
          'https://example.supabase.co/functions/v1/telemetry-heartbeat',
      anonKey: 'anon-test',
    );

    final ok = await service.sendHeartbeat(
      enabled: false,
      payload: const TelemetryPayload(
        installId: '11111111-1111-1111-1111-111111111111',
        platform: 'android',
        osVersion: 'Android 15',
        deviceModel: 'Samsung SM-S918B',
        appVersion: '1.0.0+1',
      ),
    );

    expect(ok, isFalse);
    expect(requests, 0);
  });

  test(
    'TelemetrySanitizer strips hostnames, emails, habits, and mood logs',
    () {
      final cleaned = TelemetrySanitizer.sanitizePayloadMap(<String, Object?>{
        'install_id': '  11111111-1111-1111-1111-111111111111 ',
        'platform': 'ANDROID',
        'os_version': 'Android\n15',
        'device_model': 'Pixel 8',
        'app_version': '1.0.0+1',
        'email': 'secret@example.com',
        'computerName': "Abhay's MacBook Air",
        'habits': <String>['Gym', 'Code'],
        'mood_logs': <int>[4, 5],
        'ip_address': '203.0.113.10',
      });

      expect(cleaned.keys.toSet(), TelemetrySanitizer.allowedPayloadKeys);
      expect(cleaned['platform'], 'android');
      expect(cleaned['os_version'], 'Android 15');
      expect(cleaned.containsKey('email'), isFalse);
      expect(cleaned.containsKey('computerName'), isFalse);
      expect(cleaned.containsKey('habits'), isFalse);
      expect(cleaned.containsKey('mood_logs'), isFalse);
      expect(cleaned.containsKey('ip_address'), isFalse);
    },
  );

  test(
    'toggling telemetry OFF cancels timer, sends opt_out, clears UUID',
    () async {
      final methods = <String>[];
      final client = MockClient((http.Request req) async {
        methods.add(req.method);
        return http.Response('{"ok":true}', 200);
      });
      final db = AppDatabase(NativeDatabase.memory());
      final settingsRepo = DriftSettingsRepository(db);
      final container = ProviderContainer(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          telemetryServiceProvider.overrideWithValue(
            TelemetryService(
              httpClient: client,
              endpointUrl:
                  'https://example.supabase.co/functions/v1/telemetry-heartbeat',
            ),
          ),
          anonymousDeviceMetadataProvider.overrideWithValue(
            _FakeMetadataProvider(),
          ),
        ].cast(),
      );

      final notifier = container.read(telemetryControllerProvider.notifier);
      await notifier.setEnabled(true);
      expect(container.read(telemetryControllerProvider).enabled, isTrue);
      expect(container.read(telemetryControllerProvider).installId, isNotEmpty);
      expect(notifier.hasActiveTimer, isTrue);
      expect(methods, contains('POST'));

      await notifier.setEnabled(false);
      expect(container.read(telemetryControllerProvider).enabled, isFalse);
      expect(container.read(telemetryControllerProvider).installId, isNull);
      expect(notifier.hasActiveTimer, isFalse);
      expect(methods, contains('DELETE'));
      expect(await settingsRepo.getValue(SettingKeys.telemetryInstallId), '');

      container.dispose();
      await db.close();
    },
  );

  testWidgets('PrivacyTelemetryCard defaults OFF and previews exact JSON', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: <dynamic>[
          appDatabaseProvider.overrideWithValue(db),
          anonymousDeviceMetadataProvider.overrideWithValue(
            _FakeMetadataProvider(),
          ),
        ].cast(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: SingleChildScrollView(child: PrivacyTelemetryCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Share Anonymous Usage Stats'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );

    await tester.tap(find.text('Preview exact data sent'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MacBookAir10,1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await db.close();
  });
}
