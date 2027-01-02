/// Strictly allowlisted anonymous telemetry heartbeat payload.
///
/// NEVER contains IP addresses, GPS, personal device names/hostnames,
/// emails, habit names, notes, or `mood_logs`.
class TelemetryPayload {
  const TelemetryPayload({
    required this.installId,
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.appVersion,
  });

  final String installId;
  final String platform;
  final String osVersion;
  final String deviceModel;
  final String appVersion;

  Map<String, String> toJson() {
    return <String, String>{
      'install_id': installId,
      'platform': platform,
      'os_version': osVersion,
      'device_model': deviceModel,
      'app_version': appVersion,
    };
  }
}

/// Pure-Dart sanitizer & policy for opt-in anonymous usage telemetry.
abstract final class TelemetrySanitizer {
  static const Set<String> allowedPlatforms = <String>{
    'android',
    'ios',
    'macos',
    'windows',
    'linux',
    'web',
  };

  static const Set<String> allowedPayloadKeys = <String>{
    'install_id',
    'platform',
    'os_version',
    'device_model',
    'app_version',
  };

  static const Duration heartbeatInterval = Duration(minutes: 5);

  /// Cleans control characters and caps length for safe anonymous reporting.
  static String cleanField(String raw, {required int maxLength}) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\r\n\t\x00-\x1F\x7F]'), ' ')
        .trim();
    if (cleaned.isEmpty) return 'Unknown';
    return cleaned.length > maxLength
        ? cleaned.substring(0, maxLength)
        : cleaned;
  }

  /// Strips any disallowed keys (emails, hostnames, habits, mood logs, etc.)
  /// and returns a strictly allowlisted payload map.
  static Map<String, Object?> sanitizePayloadMap(Map<String, Object?> raw) {
    final out = <String, Object?>{};
    for (final key in allowedPayloadKeys) {
      if (!raw.containsKey(key)) continue;
      final value = raw[key];
      if (value is! String) continue;
      switch (key) {
        case 'install_id':
          out[key] = value.trim().toLowerCase();
        case 'platform':
          final p = value.trim().toLowerCase();
          out[key] = allowedPlatforms.contains(p) ? p : 'web';
        case 'os_version':
          out[key] = cleanField(value, maxLength: 48);
        case 'device_model':
          out[key] = cleanField(value, maxLength: 64);
        case 'app_version':
          out[key] = cleanField(value, maxLength: 32);
      }
    }
    return out;
  }

  /// Returns `true` when telemetry is enabled and at least
  /// [heartbeatInterval] has passed since [lastSentAtUtc].
  static bool shouldSendHeartbeat({
    required bool enabled,
    required DateTime? lastSentAtUtc,
    required DateTime nowUtc,
  }) {
    if (!enabled) return false;
    if (lastSentAtUtc == null) return true;
    return nowUtc.difference(lastSentAtUtc) >= heartbeatInterval;
  }
}
