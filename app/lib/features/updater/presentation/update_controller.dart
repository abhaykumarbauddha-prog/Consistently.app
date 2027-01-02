import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/database/database_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../data/update_service.dart';
import '../domain/update_manifest.dart';
import '../domain/update_policy.dart';

final Provider<UpdateService> updateServiceProvider = Provider<UpdateService>(
  (Ref ref) => UpdateService(),
);

/// Current updater UI state (zero error popups for silent background checks).
class UpdateUiState {
  const UpdateUiState({
    this.availableManifest,
    this.lastEvaluatedManifest,
    this.lastCheckedAtUtc,
    this.chosenPlatformKey = '',
    this.skippedVersion,
    this.checking = false,
    this.downloading = false,
    this.progress = 0.0,
    this.errorMessage,
    this.installedVersion = '',
    this.installedBuild = 0,
  });

  final UpdateManifest? availableManifest;
  final UpdateManifest? lastEvaluatedManifest;
  final DateTime? lastCheckedAtUtc;
  final String chosenPlatformKey;
  final String? skippedVersion;
  final bool checking;
  final bool downloading;
  final double progress;
  final String? errorMessage;
  final String installedVersion;
  final int installedBuild;

  UpdateUiState copyWith({
    UpdateManifest? availableManifest,
    bool clearManifest = false,
    UpdateManifest? lastEvaluatedManifest,
    DateTime? lastCheckedAtUtc,
    String? chosenPlatformKey,
    String? skippedVersion,
    bool? checking,
    bool? downloading,
    double? progress,
    String? errorMessage,
    bool clearError = false,
    String? installedVersion,
    int? installedBuild,
  }) {
    return UpdateUiState(
      availableManifest: clearManifest
          ? null
          : (availableManifest ?? this.availableManifest),
      lastEvaluatedManifest:
          lastEvaluatedManifest ?? this.lastEvaluatedManifest,
      lastCheckedAtUtc: lastCheckedAtUtc ?? this.lastCheckedAtUtc,
      chosenPlatformKey: chosenPlatformKey ?? this.chosenPlatformKey,
      skippedVersion: skippedVersion ?? this.skippedVersion,
      checking: checking ?? this.checking,
      downloading: downloading ?? this.downloading,
      progress: progress ?? this.progress,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      installedVersion: installedVersion ?? this.installedVersion,
      installedBuild: installedBuild ?? this.installedBuild,
    );
  }
}

final NotifierProvider<UpdateController, UpdateUiState> updateStateProvider =
    NotifierProvider<UpdateController, UpdateUiState>(UpdateController.new);

class UpdateController extends Notifier<UpdateUiState> {
  DownloadCancelToken? _cancelToken;

  @override
  UpdateUiState build() => const UpdateUiState();

  Future<bool> isCheckEnabled() async {
    final raw = await ref
        .read(settingsRepositoryProvider)
        .getValue(SettingKeys.updateCheckEnabled);
    if (raw == null) {
      return UpdatePolicy.defaultCheckEnabled();
    }
    return raw == 'true';
  }

  Future<void> setCheckEnabled(bool enabled) async {
    await ref
        .read(settingsRepositoryProvider)
        .setValue(SettingKeys.updateCheckEnabled, enabled ? 'true' : 'false');
    if (!enabled) {
      state = state.copyWith(clearManifest: true, clearError: true);
    }
  }

  /// Checks for updates respecting the user toggle and 24-hour throttle.
  /// When [manual] is true, bypasses the throttle (still respects OFF toggle).
  Future<UpdateManifest?> checkForUpdates({bool manual = false}) async {
    final enabled = await isCheckEnabled();
    if (!enabled) {
      state = state.copyWith(checking: false, clearManifest: true);
      return null;
    }

    final settingsRepo = ref.read(settingsRepositoryProvider);
    final lastRaw = await settingsRepo.getValue(
      SettingKeys.updateLastCheckedAt,
    );
    final lastChecked = lastRaw == null ? null : DateTime.tryParse(lastRaw);
    final skipped = await settingsRepo.getValue(
      SettingKeys.updateSkippedVersion,
    );
    final nowUtc = DateTime.now().toUtc();

    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version;
    final currentBuild = int.tryParse(info.buildNumber) ?? 0;
    final platformKey = await UpdateService.resolvePlatformKey();

    state = state.copyWith(
      checking: true,
      clearError: true,
      installedVersion: currentVersion,
      installedBuild: currentBuild,
      lastCheckedAtUtc: lastChecked,
      chosenPlatformKey: platformKey,
      skippedVersion: skipped,
    );

    final manifest = await ref
        .read(updateServiceProvider)
        .fetchManifestIfAllowed(
          checkEnabled: enabled,
          lastCheckedAtUtc: lastChecked,
          nowUtc: nowUtc,
          force: manual,
        );

    if (manifest != null || manual) {
      await settingsRepo.setValue(
        SettingKeys.updateLastCheckedAt,
        nowUtc.toIso8601String(),
      );
    }

    if (manifest == null) {
      state = state.copyWith(
        checking: false,
        clearManifest: true,
        lastCheckedAtUtc: manual ? nowUtc : lastChecked,
        errorMessage: manual
            ? 'Could not reach update server. Check your connection and try again.'
            : null,
      );
      return null;
    }

    if (UpdatePolicy.shouldNotifyUser(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      skippedVersion: skipped,
      manifest: manifest,
    )) {
      state = state.copyWith(
        checking: false,
        clearError: true,
        availableManifest: manifest,
        lastEvaluatedManifest: manifest,
        lastCheckedAtUtc: nowUtc,
      );
      await _showUpdateNotification(manifest.latestVersion);
      return manifest;
    }

    state = state.copyWith(
      checking: false,
      clearManifest: true,
      clearError: true,
      lastEvaluatedManifest: manifest,
      lastCheckedAtUtc: nowUtc,
    );
    return null;
  }

  Future<void> skipVersion(String version) async {
    await ref
        .read(settingsRepositoryProvider)
        .setValue(SettingKeys.updateSkippedVersion, version.trim());
    state = state.copyWith(clearManifest: true);
  }

  void cancelDownload() {
    _cancelToken?.cancel();
    state = state.copyWith(downloading: false, progress: 0.0);
  }

  Future<bool> downloadAndInstall(UpdateManifest manifest) async {
    final platformKey = await UpdateService.resolvePlatformKey();
    final artifact =
        manifest.artifactForPlatform(platformKey) ??
        (platformKey == 'android'
            ? manifest.artifactForPlatform('android_universal')
            : null);
    if (artifact == null) {
      state = state.copyWith(
        errorMessage:
            'No update package listed for this device ($platformKey).',
      );
      return false;
    }

    final service = ref.read(updateServiceProvider);

    // iOS never downloads binaries — open store_url directly.
    if (platformKey == 'ios') {
      return service.installVerifiedArtifact(
        verifiedFile: null,
        artifact: artifact,
      );
    }

    // Play Store channel opens store_url instead of downloading APKs.
    if (platformKey.startsWith('android') &&
        distributionChannel.toLowerCase() != 'direct') {
      return service.installVerifiedArtifact(
        verifiedFile: null,
        artifact: artifact,
      );
    }

    final fileName = _fileNameForPlatform(platformKey, manifest.latestVersion);
    _cancelToken = DownloadCancelToken();
    state = state.copyWith(downloading: true, progress: 0.0, clearError: true);

    try {
      final File file = await service.downloadAndVerify(
        artifact: artifact,
        fileName: fileName,
        cancelToken: _cancelToken,
        onProgress: (double p) {
          state = state.copyWith(progress: p);
        },
      );
      state = state.copyWith(downloading: false, progress: 1.0);
      final launched = await service.installVerifiedArtifact(
        verifiedFile: file,
        artifact: artifact,
      );
      if (!launched) {
        state = state.copyWith(
          errorMessage: 'Could not open the installer for $platformKey.',
        );
      }
      return launched;
    } catch (err) {
      state = state.copyWith(
        downloading: false,
        progress: 0.0,
        errorMessage: UpdateService.friendlyErrorMessage(err),
      );
      return false;
    }
  }

  String _fileNameForPlatform(String platformKey, String version) {
    return switch (platformKey) {
      'android' => 'consistently-$version-arm64.apk',
      'android_universal' => 'consistently-$version-universal.apk',
      'macos' => 'consistently-$version-macos.dmg',
      'windows' => 'consistently-$version-windows.zip',
      'linux' => 'consistently-$version-linux.tar.gz',
      _ => 'consistently-$version.bin',
    };
  }

  Future<void> _showUpdateNotification(String version) async {
    if (kIsWeb) return;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const androidDetails = AndroidNotificationDetails(
        'app_updates',
        'App updates',
        channelDescription: 'Notifies when a new Consistently version is ready',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      );
      await plugin.show(
        id: 900001,
        title: 'Consistently v$version is ready',
        body: 'Tap to update — your local habits stay untouched.',
        notificationDetails: const NotificationDetails(android: androidDetails),
      );
    } on Object {
      // Never break app startup if notification plugin is uninitialized.
    }
  }
}
