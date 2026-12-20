import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../habits/data/log_repository.dart';
import '../../habits/domain/habit_enums.dart';
import '../domain/desktop_tray_menu_builder.dart';

/// Desktop quick-log coordinator (macOS, Windows, Linux).
///
/// Wraps `tray_manager`, `window_manager` ("close to tray"), and
/// `hotkey_manager` (global shortcut `Ctrl/Cmd + Shift + H`). Safely no-ops
/// on mobile and web platforms.
class DesktopQuickLogService with TrayListener, WindowListener {
  DesktopQuickLogService({
    required LogRepository logRepository,
    required this.onShowWindow,
    required this.onQuickAdd,
    required this.onQuit,
    required this.todayKeyProvider,
  }) : _logRepository = logRepository;

  final LogRepository _logRepository;
  final VoidCallback onShowWindow;
  final VoidCallback onQuickAdd;
  final VoidCallback onQuit;
  final String Function() todayKeyProvider;

  bool _initialized = false;
  bool _closeToTrayEnabled = true;

  bool get isSupportedDesktopPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  HotKey get _quickAddHotKey => HotKey(
    key: PhysicalKeyboardKey.keyH,
    modifiers: <HotKeyModifier>[
      defaultTargetPlatform == TargetPlatform.macOS
          ? HotKeyModifier.meta
          : HotKeyModifier.control,
      HotKeyModifier.shift,
    ],
    scope: HotKeyScope.system,
  );

  Future<void> initialize({
    bool closeToTray = true,
    String? trayIconPath,
  }) async {
    if (_initialized || !isSupportedDesktopPlatform) return;
    _closeToTrayEnabled = closeToTray;

    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    await windowManager.setPreventClose(_closeToTrayEnabled);

    trayManager.addListener(this);
    if (trayIconPath != null && trayIconPath.isNotEmpty) {
      await trayManager.setIcon(trayIconPath);
    }
    await trayManager.setToolTip('Consistently');

    await hotKeyManager.unregisterAll();
    await hotKeyManager.register(
      _quickAddHotKey,
      keyDownHandler: (_) async {
        await windowManager.show();
        await windowManager.focus();
        onQuickAdd();
      },
    );

    _initialized = true;
  }

  Future<void> setCloseToTray(bool enabled) async {
    _closeToTrayEnabled = enabled;
    if (!isSupportedDesktopPlatform) return;
    await windowManager.setPreventClose(enabled);
  }

  Future<void> updateMenu(List<TrayHabitSummary> todayHabits) async {
    if (!isSupportedDesktopPlatform || !_initialized) return;
    final entries = DesktopTrayMenuBuilder.build(todayHabits);
    final items = entries
        .map(
          (TrayMenuEntry entry) => entry.isSeparator
              ? MenuItem.separator()
              : MenuItem(
                  key: entry.key,
                  label: entry.label,
                  disabled: entry.disabled,
                ),
        )
        .toList(growable: false);

    await trayManager.setContextMenu(Menu(items: items));
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final habitId = DesktopTrayMenuBuilder.habitIdFromKey(menuItem.key);
    if (habitId != null) {
      _logRepository.setLog(
        habitId: habitId,
        date: todayKeyProvider(),
        status: HabitLogStatus.done,
        value: 1,
      );
      return;
    }

    switch (menuItem.key) {
      case DesktopTrayMenuBuilder.keyQuickAdd:
        windowManager.show();
        windowManager.focus();
        onQuickAdd();
      case DesktopTrayMenuBuilder.keyShowWindow:
        windowManager.show();
        windowManager.focus();
        onShowWindow();
      case DesktopTrayMenuBuilder.keyQuit:
        onQuit();
      default:
        break;
    }
  }

  @override
  void onWindowClose() {
    if (_closeToTrayEnabled && isSupportedDesktopPlatform) {
      windowManager.hide();
      return;
    }
    onQuit();
  }

  Future<void> dispose() async {
    if (!_initialized) return;
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    await hotKeyManager.unregisterAll();
  }
}
