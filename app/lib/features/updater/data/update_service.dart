import 'dart:async';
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

    final requestUri = force
        ? Uri.parse(url).replace(
            queryParameters: <String, String>{
              ...Uri.parse(url).queryParameters,
              't': nowUtc.millisecondsSinceEpoch.toString(),
            },
          )
        : Uri.parse(url);

    try {
      final response = await _httpClient
          .get(
            requestUri,
            headers: force
                ? const <String, String>{'Cache-Control': 'no-cache'}
                : null,
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      return UpdateManifest.fromJson(decoded.cast<String, Object?>());
    } on Object {
      // Fail silently when offline or when manifest cannot be parsed.
      return null;
    }
  }

  /// Maps any download/install exception to a plain-language message (never raw).
  static String friendlyErrorMessage(Object error) {
    if (error is UpdateSecurityException) return error.message;
    if (error is TimeoutException) {
      return 'Download timed out. Please check your internet connection and try again.';
    }
    if (error is SocketException || error is http.ClientException) {
      return 'Network connection failed. Please check your internet and try again.';
    }
    if (error is HttpException) {
      return 'Could not download the update file from the release server.';
    }
    if (error is PlatformException) {
      if (error.code == 'UNKNOWN_SOURCES_REQUIRED') {
        return 'Allow "Install unknown apps" for Consistently in Android Settings, then tap Update Now again.';
      }
      return 'Could not open the Android installer. If a signature conflict occurs, export a JSON backup in Settings, uninstall the older app once, and install this APK.';
    }
    return 'Update could not be completed. Please try downloading from the website.';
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
    final streamed = await _httpClient
        .send(request)
        .timeout(const Duration(seconds: 20));
    final finalUrl = streamed.request?.url.toString();
    if (finalUrl != null && !PlatformUpdateArtifact.isHttpsUrl(finalUrl)) {
      await streamed.stream.drain<void>();
      throw const UpdateSecurityException(
        'Update download redirected to an insecure (non-HTTPS) URL.',
      );
    }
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

  /// Returns the preferred manifest platform key for the current device,
  /// choosing `android` (arm64) vs `android_universal` by device ABI.
  static Future<String> resolvePlatformKey({
    List<String>? supportedAbisOverride,
    TargetPlatform? platformOverride,
  }) async {
    if (kIsWeb && platformOverride == null) return 'web';
    final platform = platformOverride ?? defaultTargetPlatform;
    if (platform == TargetPlatform.android) {
      List<String> abis = supportedAbisOverride ?? const <String>[];
      if (abis.isEmpty && platformOverride == null) {
        try {
          final result = await _androidInstallerChannel
              .invokeListMethod<String>('getSupportedAbis');
          abis = result ?? const <String>[];
        } on Object {
          abis = const <String>[];
        }
      }
      if (abis.any((String a) => a.toLowerCase() == 'arm64-v8a')) {
        return 'android';
      }
      if (abis.isNotEmpty) {
        return 'android_universal';
      }
      return 'android';
    }
    return switch (platform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      _ => 'android',
    };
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
