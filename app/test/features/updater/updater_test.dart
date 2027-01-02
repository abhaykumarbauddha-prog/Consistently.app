import 'dart:convert';
import 'dart:io';

import 'package:consistently/features/updater/data/update_service.dart';
import 'package:consistently/features/updater/domain/update_manifest.dart';
import 'package:consistently/features/updater/domain/update_policy.dart';
import 'package:consistently/features/updater/presentation/update_controller.dart';
import 'package:consistently/features/updater/presentation/update_diagnostics_screen.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  UpdateManifest sampleManifest({
    String version = '1.0.1',
    int build = 2,
    int? minSupportedBuild,
    String? sha =
        '0000000000000000000000000000000000000000000000000000000000000000',
    String? url = 'https://consistentlyapp.vercel.app/releases/app-1.0.1.apk',
  }) {
    return UpdateManifest(
      latestVersion: version,
      latestBuild: build,
      minSupportedBuild: minSupportedBuild,
      releaseNotes: const <String>['Bug fixes'],
      publishedAt: '2027-01-10T00:00:00Z',
      platforms: <String, PlatformUpdateArtifact>{
        'android': PlatformUpdateArtifact(
          downloadUrl: url,
          sha256: sha,
          storeUrl:
              'https://play.google.com/store/apps/details?id=app.consistently.consistently',
        ),
      },
    );
  }

  group('UpdatePolicy', () {
    test('compares semantic version and build numbers accurately', () {
      expect(
        UpdatePolicy.isUpdateAvailable(
          currentVersion: '1.0.0',
          currentBuild: 1,
          manifest: sampleManifest(version: '1.0.1', build: 1),
        ),
        isTrue,
      );
      expect(
        UpdatePolicy.isUpdateAvailable(
          currentVersion: '1.0.0',
          currentBuild: 1,
          manifest: sampleManifest(version: '1.0.0', build: 2),
        ),
        isTrue,
      );
      expect(
        UpdatePolicy.isUpdateAvailable(
          currentVersion: '1.0.1',
          currentBuild: 2,
          manifest: sampleManifest(version: '1.0.1', build: 2),
        ),
        isFalse,
      );
      expect(
        UpdatePolicy.isUpdateAvailable(
          currentVersion: '1.1.0',
          currentBuild: 2,
          manifest: sampleManifest(version: '1.0.9', build: 2),
        ),
        isFalse,
      );
    });

    test('enforces 24-hour throttling on automatic checks', () {
      final now = DateTime.utc(2027, 1, 10, 12);
      expect(
        UpdatePolicy.shouldAutoCheck(
          checkEnabled: true,
          lastCheckedAtUtc: null,
          nowUtc: now,
        ),
        isTrue,
      );
      expect(
        UpdatePolicy.shouldAutoCheck(
          checkEnabled: true,
          lastCheckedAtUtc: now.subtract(const Duration(hours: 23)),
          nowUtc: now,
        ),
        isFalse,
      );
      expect(
        UpdatePolicy.shouldAutoCheck(
          checkEnabled: true,
          lastCheckedAtUtc: now.subtract(const Duration(hours: 24)),
          nowUtc: now,
        ),
        isTrue,
      );
      expect(
        UpdatePolicy.shouldAutoCheck(
          checkEnabled: false,
          lastCheckedAtUtc: null,
          nowUtc: now,
        ),
        isFalse,
      );
    });

    test('respects skipped version persistence', () {
      final m = sampleManifest(version: '1.0.1', build: 2);
      expect(
        UpdatePolicy.shouldNotifyUser(
          currentVersion: '1.0.0',
          currentBuild: 1,
          skippedVersion: '1.0.1',
          manifest: m,
        ),
        isFalse,
      );
      expect(
        UpdatePolicy.shouldNotifyUser(
          currentVersion: '1.0.0',
          currentBuild: 1,
          skippedVersion: '1.0.0',
          manifest: m,
        ),
        isTrue,
      );
    });

    test('min_supported_build forces update even if version skipped', () {
      final forced = sampleManifest(
        version: '1.0.2',
        build: 3,
        minSupportedBuild: 2,
      );
      expect(
        UpdatePolicy.isBelowMinSupported(currentBuild: 1, manifest: forced),
        isTrue,
      );
      expect(
        UpdatePolicy.shouldNotifyUser(
          currentVersion: '1.0.0',
          currentBuild: 1,
          skippedVersion: '1.0.2',
          manifest: forced,
        ),
        isTrue,
      );
      expect(
        UpdatePolicy.comparisonSummary(
          currentVersion: '1.0.0',
          currentBuild: 1,
          skippedVersion: '1.0.2',
          manifest: forced,
        ),
        'Required update (below min build 2)',
      );
    });
  });

  group('UpdateService security & offline guarantees', () {
    test('makes ZERO network requests when checkEnabled is false', () async {
      var requests = 0;
      final client = MockClient((http.Request request) async {
        requests++;
        return http.Response('{}', 200);
      });
      final service = UpdateService(httpClient: client);

      final result = await service.fetchManifestIfAllowed(
        checkEnabled: false,
        lastCheckedAtUtc: null,
        nowUtc: DateTime.utc(2027, 1, 10),
        force: true,
      );

      expect(result, isNull);
      expect(requests, 0);
    });

    test('fails silently on network error or non-200 status', () async {
      final client = MockClient((http.Request request) async {
        return http.Response('error', 503);
      });
      final service = UpdateService(httpClient: client);

      final result = await service.fetchManifestIfAllowed(
        checkEnabled: true,
        lastCheckedAtUtc: null,
        nowUtc: DateTime.utc(2027, 1, 10),
      );
      expect(result, isNull);
    });

    test('rejects non-HTTPS download URLs before making any request', () async {
      var requests = 0;
      final client = MockClient((http.Request request) async {
        requests++;
        return http.Response('binary', 200);
      });
      final service = UpdateService(httpClient: client);
      final tempDir = await Directory.systemTemp.createTemp('upd_http_');
      try {
        await expectLater(
          service.downloadAndVerify(
            artifact: const PlatformUpdateArtifact(
              downloadUrl: 'http://insecure.example.com/app.apk',
              sha256:
                  '0000000000000000000000000000000000000000000000000000000000000000',
            ),
            fileName: 'app.apk',
            targetDirectory: tempDir,
          ),
          throwsA(isA<UpdateSecurityException>()),
        );
        expect(requests, 0);
      } finally {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      }
    });

    test(
      'verifies valid SHA-256 and deletes tampered files immediately',
      () async {
        final goodBytes = utf8.encode('valid-consistently-apk-bytes');
        final goodHash = sha256.convert(goodBytes).toString();
        final client = MockClient((http.Request request) async {
          return http.Response.bytes(goodBytes, 200);
        });
        final service = UpdateService(httpClient: client);
        final tempDir = await Directory.systemTemp.createTemp('upd_sha_');

        try {
          // Valid hash succeeds and keeps file.
          final verified = await service.downloadAndVerify(
            artifact: PlatformUpdateArtifact(
              downloadUrl: 'https://consistently.app/releases/app.apk',
              sha256: goodHash,
            ),
            fileName: 'good.apk',
            targetDirectory: tempDir,
          );
          expect(await verified.exists(), isTrue);

          // Tampered hash throws and deletes the downloaded file.
          await expectLater(
            service.downloadAndVerify(
              artifact: const PlatformUpdateArtifact(
                downloadUrl: 'https://consistently.app/releases/app.apk',
                sha256:
                    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
              ),
              fileName: 'bad.apk',
              targetDirectory: tempDir,
            ),
            throwsA(isA<UpdateSecurityException>()),
          );
          expect(await File('${tempDir.path}/bad.apk').exists(), isFalse);
        } finally {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        }
      },
    );

    test(
      'rejects insecure redirect to HTTP and allows HTTPS redirect',
      () async {
        final goodBytes = utf8.encode('redirected-ok');
        final goodHash = sha256.convert(goodBytes).toString();
        final tempDir = await Directory.systemTemp.createTemp('upd_redir_');

        try {
          // HTTPS -> HTTPS redirect succeeds
          final httpsRedirectClient = MockClient.streaming((
            http.BaseRequest req,
            http.ByteStream body,
          ) async {
            final finalReq = http.Request(
              'GET',
              Uri.parse('https://cdn.example.com/app.apk'),
            );
            return http.StreamedResponse(
              Stream<List<int>>.value(goodBytes),
              200,
              request: finalReq,
            );
          });
          final okFile = await UpdateService(httpClient: httpsRedirectClient)
              .downloadAndVerify(
                artifact: PlatformUpdateArtifact(
                  downloadUrl: 'https://github.com/releases/app.apk',
                  sha256: goodHash,
                ),
                fileName: 'redir-ok.apk',
                targetDirectory: tempDir,
              );
          expect(await okFile.exists(), isTrue);

          // HTTPS -> HTTP redirect throws UpdateSecurityException
          final httpDowngradeClient = MockClient.streaming((
            http.BaseRequest req,
            http.ByteStream body,
          ) async {
            final finalReq = http.Request(
              'GET',
              Uri.parse('http://downgrade.example.com/app.apk'),
            );
            return http.StreamedResponse(
              Stream<List<int>>.value(goodBytes),
              200,
              request: finalReq,
            );
          });
          await expectLater(
            UpdateService(httpClient: httpDowngradeClient).downloadAndVerify(
              artifact: PlatformUpdateArtifact(
                downloadUrl: 'https://github.com/releases/app.apk',
                sha256: goodHash,
              ),
              fileName: 'redir-bad.apk',
              targetDirectory: tempDir,
            ),
            throwsA(isA<UpdateSecurityException>()),
          );
        } finally {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        }
      },
    );

    test('maps network/socket failures to friendly messages', () {
      expect(
        UpdateService.friendlyErrorMessage(
          const SocketException('Connection refused'),
        ),
        contains('Network connection failed'),
      );
      expect(
        UpdateService.friendlyErrorMessage(const HttpException('Status 404')),
        contains('Could not download the update file'),
      );
    });

    test('resolves Android ABI to arm64 vs universal', () async {
      expect(
        await UpdateService.resolvePlatformKey(
          platformOverride: TargetPlatform.android,
          supportedAbisOverride: const <String>['arm64-v8a', 'armeabi-v7a'],
        ),
        'android',
      );
      expect(
        await UpdateService.resolvePlatformKey(
          platformOverride: TargetPlatform.android,
          supportedAbisOverride: const <String>['armeabi-v7a'],
        ),
        'android_universal',
      );
    });
  });

  group('UpdateDiagnosticsScreen', () {
    testWidgets('renders diagnostics fields and Check now button', (
      WidgetTester tester,
    ) async {
      final manifest = sampleManifest(version: '1.0.4', build: 5);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            updateStateProvider.overrideWith(
              () => _FakeUpdateController(
                UpdateUiState(
                  installedVersion: '1.0.3',
                  installedBuild: 4,
                  lastEvaluatedManifest: manifest,
                  lastCheckedAtUtc: DateTime.utc(2027, 1, 2, 10),
                  chosenPlatformKey: 'android',
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: UpdateDiagnosticsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update diagnostics'), findsOneWidget);
      expect(find.text('v1.0.3+4'), findsOneWidget);
      expect(find.text('v1.0.4+5'), findsOneWidget);
      expect(find.text(UpdatePolicy.manifestUrl), findsOneWidget);
      expect(find.text('Update available (v1.0.4+5)'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Check now'), findsOneWidget);
    });
  });
}

class _FakeUpdateController extends UpdateController {
  _FakeUpdateController(this._initial);
  final UpdateUiState _initial;

  @override
  UpdateUiState build() => _initial;
}
