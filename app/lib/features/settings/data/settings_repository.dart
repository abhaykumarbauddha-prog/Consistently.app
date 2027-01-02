import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// Canonical keys stored in the `settings` table.
abstract final class SettingKeys {
  static const String themeMode = 'theme_mode';
  static const String accentColor = 'accent_color';
  static const String weekStartDay = 'week_start_day';
  static const String reminderDefaultTime = 'reminder_default_time';
  static const String locale = 'locale';
  static const String onboardingComplete = 'onboarding_complete';
  static const String aiEnabled = 'ai_enabled';
  static const String quickAddHotkey = 'quick_add_hotkey';
  static const String helpImproveOptIn = 'help_improve_opt_in';
  static const String hardDayIntroSeen = 'hard_day_intro_seen';
  static const String firstLaunchDate = 'first_launch_date';
  static const String minimalModeEnabled = 'minimal_mode_enabled';
  static const String moduleGoalsEnabled = 'module_goals_enabled';
  static const String moduleTop3Enabled = 'module_top3_enabled';
  static const String moduleEveningCheckinEnabled =
      'module_evening_checkin_enabled';
  static const String moduleMoodEnabled = 'module_mood_enabled';
  static const String moduleExamModeEnabled = 'module_exam_mode_enabled';
  static const String weeklyResetDismissedWeek = 'weekly_reset_dismissed_week';
  static const String identityStatement = 'identity_statement';
  static const String updateCheckEnabled = 'update_check_enabled';
  static const String updateLastCheckedAt = 'update_last_checked_at';
  static const String updateSkippedVersion = 'update_skipped_version';
  static const String telemetryEnabled = 'telemetry_enabled';
  static const String telemetryInstallId = 'telemetry_install_id';
}

abstract interface class SettingsRepository {
  Future<String?> getValue(String key);

  Future<void> setValue(String key, String value, {DateTime? now});

  Stream<Map<String, String>> watchAll();
}

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<String?> getValue(String key) async {
    final row =
        await (_db.select(_db.settings)..where(
              ($SettingsTable t) => t.key.equals(key) & t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> setValue(String key, String value, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    final existing = await (_db.select(
      _db.settings,
    )..where(($SettingsTable t) => t.key.equals(key))).getSingleOrNull();

    if (existing != null) {
      await (_db.update(
        _db.settings,
      )..where(($SettingsTable t) => t.key.equals(key))).write(
        SettingsCompanion(
          value: Value<String>(value),
          deletedAt: const Value<DateTime?>(null),
          updatedAt: Value<DateTime>(timestamp),
        ),
      );
      return;
    }

    await _db
        .into(_db.settings)
        .insert(
          SettingsCompanion.insert(
            key: key,
            value: value,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
  }

  @override
  Stream<Map<String, String>> watchAll() {
    final query = _db.select(_db.settings)
      ..where(($SettingsTable t) => t.deletedAt.isNull());
    return query.watch().map((List<Setting> rows) {
      return <String, String>{for (final row in rows) row.key: row.value};
    });
  }
}
