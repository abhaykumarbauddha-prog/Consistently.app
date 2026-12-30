import 'dart:convert';
import 'dart:io';

import 'package:consistently/features/updater/data/update_service.dart';
import 'package:consistently/features/updater/domain/update_manifest.dart';
import 'package:consistently/features/updater/domain/update_policy.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  UpdateManifest sampleManifest({
    String version = '1.0.1',
    int build = 2,
    String? sha =
        '0000000000000000000000000000000000000000000000000000000000000000',
    String? url = 'https://consistently.app/releases/app-1.0.1.apk',
  }) {
    return UpdateManifest(
      latestVersion: version,
      latestBuild: build,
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
  });
}
