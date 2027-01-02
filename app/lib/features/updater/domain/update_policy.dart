import 'update_manifest.dart';

/// Compile-time distribution channel (`--dart-define=DISTRIBUTION_CHANNEL=play_store`).
const String distributionChannel = String.fromEnvironment(
  'DISTRIBUTION_CHANNEL',
  defaultValue: 'direct',
);

/// Pure-Dart version comparison, throttling, and privacy policy for updates.
abstract final class UpdatePolicy {
  /// Default manifest URL (zero tracking, static JSON).
  static const String manifestUrl =
      'https://consistentlyapp.vercel.app/version.json';

  /// Minimum interval between automatic background update checks.
  static const Duration checkInterval = Duration(hours: 24);

  /// Default setting value: ON for `direct` builds, OFF for store builds.
  static bool defaultCheckEnabled({String channel = distributionChannel}) {
    return channel.toLowerCase() == 'direct';
  }

  /// Parses `X.Y.Z` (ignoring any `-prerelease` or `+build` suffix).
  static List<int> parseSemVer(String version) {
    final core = version.split('+').first.split('-').first.trim();
    final parts = core.split('.');
    return List<int>.generate(
      3,
      (int i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
      growable: false,
    );
  }

  /// Returns `true` when [currentBuild] is strictly below `min_supported_build`.
  static bool isBelowMinSupported({
    required int currentBuild,
    required UpdateManifest manifest,
  }) {
    final minBuild = manifest.minSupportedBuild;
    return minBuild != null && currentBuild < minBuild;
  }

  /// Returns `true` when [manifest] is strictly newer than the installed
  /// [currentVersion] + [currentBuild], or below `min_supported_build`.
  static bool isUpdateAvailable({
    required String currentVersion,
    required int currentBuild,
    required UpdateManifest manifest,
  }) {
    if (isBelowMinSupported(currentBuild: currentBuild, manifest: manifest)) {
      return true;
    }
    if (manifest.latestBuild > currentBuild) return true;
    final installed = parseSemVer(currentVersion);
    final remote = parseSemVer(manifest.latestVersion);
    for (var i = 0; i < 3; i++) {
      if (remote[i] > installed[i]) return true;
      if (remote[i] < installed[i]) return false;
    }
    return false;
  }

  /// Returns `true` if automatic update check is allowed right now.
  static bool shouldAutoCheck({
    required bool checkEnabled,
    required DateTime? lastCheckedAtUtc,
    required DateTime nowUtc,
  }) {
    if (!checkEnabled) return false;
    if (lastCheckedAtUtc == null) return true;
    return nowUtc.difference(lastCheckedAtUtc) >= checkInterval;
  }

  /// Returns `true` if [manifest] should be surfaced to the user (newer and
  /// not explicitly skipped, or forced by `min_supported_build`).
  static bool shouldNotifyUser({
    required String currentVersion,
    required int currentBuild,
    required String? skippedVersion,
    required UpdateManifest manifest,
  }) {
    if (isBelowMinSupported(currentBuild: currentBuild, manifest: manifest)) {
      return true;
    }
    if (!isUpdateAvailable(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      manifest: manifest,
    )) {
      return false;
    }
    return skippedVersion?.trim() != manifest.latestVersion.trim();
  }

  /// Human-readable comparison result for Update Diagnostics.
  static String comparisonSummary({
    required String currentVersion,
    required int currentBuild,
    required String? skippedVersion,
    required UpdateManifest? manifest,
  }) {
    if (manifest == null) return 'Not checked yet';
    if (isBelowMinSupported(currentBuild: currentBuild, manifest: manifest)) {
      return 'Required update (below min build ${manifest.minSupportedBuild})';
    }
    if (!isUpdateAvailable(
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      manifest: manifest,
    )) {
      return 'Up to date';
    }
    if (skippedVersion?.trim() == manifest.latestVersion.trim()) {
      return 'Update available (skipped v${manifest.latestVersion})';
    }
    return 'Update available (v${manifest.latestVersion}+${manifest.latestBuild})';
  }
}
