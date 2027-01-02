import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/database_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../data/anonymous_device_metadata.dart';
import '../data/telemetry_service.dart';
import '../domain/telemetry_models.dart';

final Provider<TelemetryService> telemetryServiceProvider =
    Provider<TelemetryService>((Ref ref) => TelemetryService());

final Provider<AnonymousDeviceMetadataProvider>
anonymousDeviceMetadataProvider = Provider<AnonymousDeviceMetadataProvider>(
  (Ref ref) => AnonymousDeviceMetadataProvider(),
);

class TelemetryState {
  const TelemetryState({
    this.enabled = false,
    this.installId,
    this.lastSentAtUtc,
    this.previewPayload,
  });

  final bool enabled;
  final String? installId;
  final DateTime? lastSentAtUtc;
  final Map<String, String>? previewPayload;

  TelemetryState copyWith({
    bool? enabled,
    String? installId,
    bool clearInstallId = false,
    DateTime? lastSentAtUtc,
    bool clearLastSent = false,
    Map<String, String>? previewPayload,
  }) {
    return TelemetryState(
      enabled: enabled ?? this.enabled,
      installId: clearInstallId ? null : (installId ?? this.installId),
      lastSentAtUtc: clearLastSent
          ? null
          : (lastSentAtUtc ?? this.lastSentAtUtc),
      previewPayload: previewPayload ?? this.previewPayload,
    );
  }
}

final NotifierProvider<TelemetryController, TelemetryState>
telemetryControllerProvider =
    NotifierProvider<TelemetryController, TelemetryState>(
      TelemetryController.new,
    );

class TelemetryController extends Notifier<TelemetryState> {
  static const Uuid _uuid = Uuid();
  Timer? _heartbeatTimer;

  @override
  TelemetryState build() {
    ref.onDispose(_cancelTimer);
    unawaited(_hydrate());
    return const TelemetryState();
  }

  void _cancelTimer() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  Future<void> _hydrate() async {
    final settings = ref.read(settingsRepositoryProvider);
    final rawEnabled = await settings.getValue(SettingKeys.telemetryEnabled);
    final enabled = rawEnabled == 'true';
    final installId = enabled
        ? await settings.getValue(SettingKeys.telemetryInstallId)
        : null;
    final meta = await ref.read(anonymousDeviceMetadataProvider).getMetadata();

    final preview = TelemetryPayload(
      installId: installId ?? '(generated only if you opt in)',
      platform: meta.platform,
      osVersion: meta.osVersion,
      deviceModel: meta.deviceModel,
      appVersion: meta.appVersion,
    ).toJson();

    state = state.copyWith(
      enabled: enabled,
      installId: installId,
      previewPayload: preview,
    );

    if (enabled && installId != null) {
      _startTimer();
      unawaited(sendHeartbeatIfDue());
    }
  }

  void _startTimer() {
    _cancelTimer();
    _heartbeatTimer = Timer.periodic(
      TelemetrySanitizer.heartbeatInterval,
      (_) => unawaited(sendHeartbeatIfDue()),
    );
  }

  /// Enables or disables opt-in telemetry.
  ///
  /// - ON: generates a random UUID, starts 5-min heartbeat timer, sends one
  ///   heartbeat immediately.
  /// - OFF: cancels timer immediately, fires best-effort opt-out delete, and
  ///   clears `telemetry_install_id` from local Settings.
  Future<void> setEnabled(bool enabled) async {
    final settings = ref.read(settingsRepositoryProvider);

    if (!enabled) {
      _cancelTimer();
      final existingId =
          state.installId ??
          await settings.getValue(SettingKeys.telemetryInstallId);
      await settings.setValue(SettingKeys.telemetryEnabled, 'false');
      await settings.setValue(SettingKeys.telemetryInstallId, '');
      state = state.copyWith(
        enabled: false,
        clearInstallId: true,
        clearLastSent: true,
      );
      if (existingId != null && existingId.isNotEmpty) {
        await ref
            .read(telemetryServiceProvider)
            .sendOptOut(installId: existingId);
      }
      return;
    }

    final installId =
        state.installId ??
        await settings.getValue(SettingKeys.telemetryInstallId);
    final activeId = (installId == null || installId.isEmpty)
        ? _uuid.v4()
        : installId;

    await settings.setValue(SettingKeys.telemetryEnabled, 'true');
    await settings.setValue(SettingKeys.telemetryInstallId, activeId);

    final meta = await ref.read(anonymousDeviceMetadataProvider).getMetadata();
    final preview = TelemetryPayload(
      installId: activeId,
      platform: meta.platform,
      osVersion: meta.osVersion,
      deviceModel: meta.deviceModel,
      appVersion: meta.appVersion,
    ).toJson();

    state = state.copyWith(
      enabled: true,
      installId: activeId,
      previewPayload: preview,
    );
    _startTimer();
    await sendHeartbeatIfDue(force: true);
  }

  Future<bool> sendHeartbeatIfDue({bool force = false}) async {
    if (!state.enabled || state.installId == null || state.installId!.isEmpty) {
      return false;
    }
    final nowUtc = DateTime.now().toUtc();
    if (!force &&
        !TelemetrySanitizer.shouldSendHeartbeat(
          enabled: state.enabled,
          lastSentAtUtc: state.lastSentAtUtc,
          nowUtc: nowUtc,
        )) {
      return false;
    }

    final meta = await ref.read(anonymousDeviceMetadataProvider).getMetadata();
    final payload = TelemetryPayload(
      installId: state.installId!,
      platform: meta.platform,
      osVersion: meta.osVersion,
      deviceModel: meta.deviceModel,
      appVersion: meta.appVersion,
    );
    final ok = await ref
        .read(telemetryServiceProvider)
        .sendHeartbeat(enabled: state.enabled, payload: payload);
    if (ok) {
      state = state.copyWith(
        lastSentAtUtc: nowUtc,
        previewPayload: payload.toJson(),
      );
    }
    return ok;
  }

  bool get hasActiveTimer => _heartbeatTimer?.isActive ?? false;
}
