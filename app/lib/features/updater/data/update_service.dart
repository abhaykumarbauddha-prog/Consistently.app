import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/update_manifest.dart';
import '../domain/update_policy.dart';

/// Thrown when a downloaded artifact fails HTTPS or SHA-256 verification.
class UpdateSecurityException implements Exception {
  const UpdateSecurityException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Simple cancellation token for streaming update downloads.
class DownloadCancelToken {
  bool isCancelled = false;

  void cancel() {
    isCancelled = true;
  }
}

/// Offline-safe update manifest fetcher, SHA-256 verifier, and platform
/// installer launcher. Never touches the local Drift SQLite database.
class UpdateService {
  UpdateService({http.Client? httpClient, this.manifestUrl})
    : _httpClient = httpClient ?? http.Client();

  static const MethodChannel _androidInstallerChannel = MethodChannel(
    'app.consistently/updater',
  );

  final http.Client _httpClient;
  final String? manifestUrl;

  /// Fetches the static manifest only when [checkEnabled] is `true`.
  ///
  /// When [checkEnabled] is `false` or offline/error occurs, returns `null`
  /// silently with zero error popups and (when OFF) zero network calls.
  Future<UpdateManifest?> fetchManifestIfAllowed({
    required bool checkEnabled,
    required DateTime? lastCheckedAtUtc,
    required DateTime nowUtc,
    bool force = false,
  }) async {
    if (!checkEnabled) return null;
    if (!force &&
        !UpdatePolicy.shouldAutoCheck(
          checkEnabled: checkEnabled,
          lastCheckedAtUtc: lastCheckedAtUtc,
          nowUtc: nowUtc,
        )) {
      return null;
    }

    final url = manifestUrl ?? UpdatePolicy.manifestUrl;
    if (!PlatformUpdateArtifact.isHttpsUrl(url)) return null;

    try {
      final response = await _httpClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      return UpdateManifest.fromJson(decoded.cast<String, Object?>());
    } on Object {
      // Fail silently when offline or when manifest cannot be parsed.
      return null;
    }
  }

  /// Computes lowercase hex SHA-256 digest of [file].
  static Future<String> computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase();
  }

  /// Verifies [file]'s SHA-256 against [expectedSha256]. Deletes [file] and
  /// throws [UpdateSecurityException] on mismatch or invalid checksum.
  static Future<void> verifySha256OrDelete({
    required File file,
    required String? expectedSha256,
  }) async {
    final expected = expectedSha256?.trim().toLowerCase() ?? '';
    if (expected.length != 64) {
      if (await file.exists()) await file.delete();
      throw const UpdateSecurityException(
        'Missing or invalid SHA-256 checksum in update manifest.',
      );
    }

    final actual = await computeFileSha256(file);
    if (actual != expected) {
      if (await file.exists()) await file.delete();
      throw UpdateSecurityException(
        'SHA-256 mismatch: expected $expected, got $actual. File deleted.',
      );
    }
  }

  /// Downloads [artifact] into the app's temp/cache directory with live
  /// progress callbacks and SHA-256 verification before returning the file.
  Future<File> downloadAndVerify({
    required PlatformUpdateArtifact artifact,
    required String fileName,
    DownloadCancelToken? cancelToken,
    void Function(double progress)? onProgress,
    Directory? targetDirectory,
  }) async {
    final url = artifact.downloadUrl;
    if (!PlatformUpdateArtifact.isHttpsUrl(url)) {
      throw const UpdateSecurityException(
        'Refusing to download update over non-HTTPS URL.',
      );
    }

    final dir = targetDirectory ?? await getTemporaryDirectory();
    final outFile = File('${dir.path}/$fileName');
    if (await outFile.exists()) await outFile.delete();

    final request = http.Request('GET', Uri.parse(url!));
    final streamed = await _httpClient.send(request);
    if (streamed.statusCode != 200) {
      throw HttpException(
        'Download failed with status ${streamed.statusCode}.',
      );
    }

    final totalBytes = streamed.contentLength ?? 0;
    var received = 0;
    final sink = outFile.openWrite();
    try {
      await for (final chunk in streamed.stream) {
        if (cancelToken?.isCancelled ?? false) {
          await sink.close();
          if (await outFile.exists()) await outFile.delete();
          throw const UpdateSecurityException('Download cancelled.');
        }
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          onProgress((received / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
    } catch (_) {
      await sink.close();
      if (await outFile.exists()) await outFile.delete();
      rethrow;
    }

    await verifySha256OrDelete(file: outFile, expectedSha256: artifact.sha256);
    onProgress?.call(1.0);
    return outFile;
  }

  /// Launches platform installer (Android APK intent / desktop opener) or
  /// opens `store_url` on iOS.
  Future<bool> installVerifiedArtifact({
    required File? verifiedFile,
    required PlatformUpdateArtifact artifact,
  }) async {
    if (kIsWeb) return false;

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (!artifact.hasSecureStoreUrl) return false;
      return launchUrl(
        Uri.parse(artifact.storeUrl!),
        mode: LaunchMode.externalApplication,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      if (verifiedFile == null) {
        if (!artifact.hasSecureStoreUrl) return false;
        return launchUrl(
          Uri.parse(artifact.storeUrl!),
          mode: LaunchMode.externalApplication,
        );
      }
      final ok = await _androidInstallerChannel.invokeMethod<bool>(
        'installApk',
        <String, String>{'path': verifiedFile.path},
      );
      return ok ?? false;
    }

    if (verifiedFile != null) {
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final result = await Process.run('open', <String>[verifiedFile.path]);
        return result.exitCode == 0;
      }
      if (defaultTargetPlatform == TargetPlatform.windows) {
        final result = await Process.run('explorer', <String>[
          verifiedFile.path,
        ]);
        return result.exitCode == 0;
      }
      if (defaultTargetPlatform == TargetPlatform.linux) {
        final result = await Process.run('xdg-open', <String>[
          verifiedFile.path,
        ]);
        return result.exitCode == 0;
      }
    }

    if (artifact.hasSecureDownloadUrl) {
      return launchUrl(
        Uri.parse(artifact.downloadUrl!),
        mode: LaunchMode.externalApplication,
      );
    }
    return false;
  }

  static String currentPlatformKey() {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }
}
