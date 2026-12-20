# Desktop Quick-Log (Phase 9A)

## Packages Chosen (verified on pub.dev)

| Package | Why chosen | Platforms |
|---------|-----------|-----------|
| `tray_manager` (leanflutter) | Native system tray / menu-bar icon, dynamic context menu, and click listeners | macOS, Windows, Linux |
| `window_manager` (leanflutter) | Window hide/show and `setPreventClose(true)` for "close to tray" behavior | macOS, Windows, Linux |
| `hotkey_manager` (leanflutter) | System-wide global shortcut (`Ctrl/Cmd + Shift + H`) to summon quick add | macOS, Windows, Linux |

## Design

- **Pure-Dart menu model (`DesktopTrayMenuBuilder`):** Given today's `Habit` items and completed habit IDs, generates remaining-habit menu items (prefix key `habit:<id>`) plus standard actions (`show_window`, `quick_add`, `quit`). Zero native dependencies so it is fully unit-tested.
- **Native service (`DesktopQuickLogService`):** Guards strictly on `isSupportedDesktopPlatform` (`macOS`, `Windows`, `Linux`). No-ops on Android, iOS, and Web.
- **Close to tray:** Uses `windowManager.setPreventClose(true)` when enabled; hides the window instead of terminating the process.
- **Global shortcut:** Registers `Ctrl/Cmd + Shift + H` via `hotKeyManager` with `HotKeyScope.system` to restore the window and trigger quick add.

## Platform Verification Status

| OS | Status | Notes |
|----|--------|-------|
| **macOS** | `UNVERIFIED` | Requires interactive launch (`cd app && flutter run -d macos`) and menu-bar icon asset check. |
| **Windows** | `UNVERIFIED` | No Windows host in this environment. |
| **Linux** | `UNVERIFIED` | No Linux host in this environment (note: `libayatana-appindicator3-dev` is commonly required by `tray_manager` on Ubuntu/Debian). |
