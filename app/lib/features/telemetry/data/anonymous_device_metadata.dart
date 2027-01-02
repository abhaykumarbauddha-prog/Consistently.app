import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/telemetry_models.dart';

/// Coarse, non-identifying device metadata snapshot cached in memory.
class AnonymousDeviceMetadata {
  const AnonymousDeviceMetadata({
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.appVersion,
  });

  final String platform;
  final String osVersion;
  final String deviceModel;
  final String appVersion;
}

/// Reads ONLY coarse, non-identifying OS/model metadata once and caches it.
///
/// Explicitly NEVER reads:
/// - Android serial, fingerprint, or androidId
/// - iOS `name` or `identifierForVendor`
/// - macOS `computerName` or `hostName`
/// - Windows `computerName` or `userName`
/// - Linux `machineId` or hostname
class AnonymousDeviceMetadataProvider {
  AnonymousDeviceMetadataProvider({DeviceInfoPlugin? deviceInfo})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;
  AnonymousDeviceMetadata? _cached;

  Future<AnonymousDeviceMetadata> getMetadata() async {
    if (_cached != null) return _cached!;

    final pkg = await PackageInfo.fromPlatform();
    final appVersion = TelemetrySanitizer.cleanField(
      '${pkg.version}+${pkg.buildNumber}',
      maxLength: 32,
    );

    if (kIsWeb) {
      _cached = AnonymousDeviceMetadata(
        platform: 'web',
        osVersion: 'Web',
        deviceModel: 'Browser',
        appVersion: appVersion,
      );
      return _cached!;
    }

    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await _deviceInfo.androidInfo;
          _cached = AnonymousDeviceMetadata(
            platform: 'android',
            osVersion: TelemetrySanitizer.cleanField(
              'Android ${info.version.release}',
              maxLength: 48,
            ),
            deviceModel: TelemetrySanitizer.cleanField(
              '${info.manufacturer} ${info.model}',
              maxLength: 64,
            ),
            appVersion: appVersion,
          );
        case TargetPlatform.iOS:
          final info = await _deviceInfo.iosInfo;
          _cached = AnonymousDeviceMetadata(
            platform: 'ios',
            osVersion: TelemetrySanitizer.cleanField(
              'iOS ${info.systemVersion}',
              maxLength: 48,
            ),
            deviceModel: TelemetrySanitizer.cleanField(
              info.utsname.machine,
              maxLength: 64,
            ),
            appVersion: appVersion,
          );
        case TargetPlatform.macOS:
          final info = await _deviceInfo.macOsInfo;
          _cached = AnonymousDeviceMetadata(
            platform: 'macos',
            osVersion: TelemetrySanitizer.cleanField(
              'macOS ${info.majorVersion}.${info.minorVersion}',
              maxLength: 48,
            ),
            deviceModel: TelemetrySanitizer.cleanField(
              info.model,
              maxLength: 64,
            ),
            appVersion: appVersion,
          );
        case TargetPlatform.windows:
          final info = await _deviceInfo.windowsInfo;
          _cached = AnonymousDeviceMetadata(
            platform: 'windows',
            osVersion: TelemetrySanitizer.cleanField(
              'Windows ${info.majorVersion}.${info.minorVersion}',
              maxLength: 48,
            ),
            deviceModel: TelemetrySanitizer.cleanField(
              'Windows ${info.numberOfCores}-core',
              maxLength: 64,
            ),
            appVersion: appVersion,
          );
        case TargetPlatform.linux:
          final info = await _deviceInfo.linuxInfo;
          _cached = AnonymousDeviceMetadata(
            platform: 'linux',
            osVersion: TelemetrySanitizer.cleanField(
              info.prettyName,
              maxLength: 48,
            ),
            deviceModel: 'Linux',
            appVersion: appVersion,
          );
        case TargetPlatform.fuchsia:
          _cached = AnonymousDeviceMetadata(
            platform: 'web',
            osVersion: 'Fuchsia',
            deviceModel: 'Unknown',
            appVersion: appVersion,
          );
      }
    } on Object {
      _cached = AnonymousDeviceMetadata(
        platform: defaultTargetPlatform.name.toLowerCase(),
        osVersion: 'Unknown',
        deviceModel: 'Unknown',
        appVersion: appVersion,
      );
    }

    return _cached!;
  }
}
