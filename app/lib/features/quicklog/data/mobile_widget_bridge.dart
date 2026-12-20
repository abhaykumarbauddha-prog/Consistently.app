import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../domain/widget_payload.dart';

/// Thin bridge over `home_widget` (0.11.0) for Android & iOS widgets.
class MobileWidgetBridge {
  const MobileWidgetBridge({
    this.androidWidgetName = 'ConsistentlyWidgetProvider',
    this.iOSWidgetName = 'ConsistentlyWidget',
  });

  final String androidWidgetName;
  final String iOSWidgetName;

  bool get isSupportedMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> publishToday(WidgetPayload payload) async {
    if (!isSupportedMobilePlatform) return;
    await HomeWidget.saveWidgetData<String>(
      WidgetPayload.storageKey,
      payload.toJsonString(),
    );
    await HomeWidget.updateWidget(
      androidName: androidWidgetName,
      iOSName: iOSWidgetName,
    );
  }

  Future<void> registerInteractivityCallback(
    Future<void> Function(Uri? uri) callback,
  ) async {
    if (!isSupportedMobilePlatform) return;
    await HomeWidget.registerInteractivityCallback(callback);
  }
}
