import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/telemetry_models.dart';

/// Compile-time endpoint configuration (empty by default -> ZERO network calls).
const String telemetryEndpointEnv = String.fromEnvironment(
  'TELEMETRY_ENDPOINT',
  defaultValue: '',
);

const String supabaseAnonKeyEnv = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: '',
);

/// Offline-first, opt-in telemetry client.
///
/// Guarantees ZERO network calls when `enabled == false` or when
/// [endpointUrl] is empty. Fails silently when offline.
class TelemetryService {
  TelemetryService({
    http.Client? httpClient,
    this.endpointUrl = telemetryEndpointEnv,
    this.anonKey = supabaseAnonKeyEnv,
  }) : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  final String endpointUrl;
  final String anonKey;

  bool get isConfigured {
    final trimmed = endpointUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty;
  }

  /// Sends an anonymous heartbeat ONLY when [enabled] is `true` and configured.
  Future<bool> sendHeartbeat({
    required bool enabled,
    required TelemetryPayload payload,
  }) async {
    if (!enabled || !isConfigured) return false;

    final sanitized = TelemetrySanitizer.sanitizePayloadMap(payload.toJson());
    try {
      final resp = await _httpClient
          .post(
            Uri.parse(endpointUrl.trim()),
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (anonKey.isNotEmpty) 'apikey': anonKey,
              if (anonKey.startsWith('eyJ')) 'Authorization': 'Bearer $anonKey',
            },
            body: jsonEncode(sanitized),
          )
          .timeout(const Duration(seconds: 6));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } on Object {
      // Fail silently — zero popups when offline.
      return false;
    }
  }

  /// Best-effort opt-out deletion of the caller's anonymous `install_id`.
  Future<bool> sendOptOut({required String installId}) async {
    if (!isConfigured || installId.trim().isEmpty) return false;

    try {
      final resp = await _httpClient
          .delete(
            Uri.parse(endpointUrl.trim()),
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (anonKey.isNotEmpty) 'apikey': anonKey,
              if (anonKey.startsWith('eyJ')) 'Authorization': 'Bearer $anonKey',
            },
            body: jsonEncode(<String, String>{
              'action': 'opt_out',
              'install_id': installId.trim().toLowerCase(),
            }),
          )
          .timeout(const Duration(seconds: 6));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } on Object {
      return false;
    }
  }
}
