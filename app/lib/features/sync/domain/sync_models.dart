/// Feature-flag configuration for optional cloud sync.
///
/// Defaults to `false` so the app remains 100% offline-first unless explicitly
/// enabled at build time with `--dart-define=ENABLE_CLOUD_SYNC=true`.
abstract final class SyncConfig {
  static const bool enableCloudSync = bool.fromEnvironment(
    'ENABLE_CLOUD_SYNC',
    defaultValue: false,
  );
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
}

enum SyncEntityType { habits, habitLogs, settings }

enum SyncOperation { upsert, delete }

/// Remote/local row envelope used for LWW timestamp comparison.
class SyncRecord {
  const SyncRecord({
    required this.entityType,
    required this.entityId,
    required this.updatedAt,
    this.deletedAt,
    required this.data,
  });

  final SyncEntityType entityType;
  final String entityId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final Map<String, Object?> data;
}

/// Outbound local mutation queued for push when online.
class SyncQueueEntry {
  const SyncQueueEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    this.retryCount = 0,
    this.lastError,
  });

  final String id;
  final SyncEntityType entityType;
  final String entityId;
  final SyncOperation operation;
  final Map<String, Object?> payload;
  final int retryCount;
  final String? lastError;
}

/// Summary of one pull-then-push sync cycle.
class SyncCycleResult {
  const SyncCycleResult({
    required this.skippedBecauseDisabled,
    required this.pulledApplied,
    required this.pulledSkippedOlder,
    required this.pushedSucceeded,
    required this.pushedFailed,
  });

  const SyncCycleResult.disabled()
    : skippedBecauseDisabled = true,
      pulledApplied = 0,
      pulledSkippedOlder = 0,
      pushedSucceeded = 0,
      pushedFailed = 0;

  final bool skippedBecauseDisabled;
  final int pulledApplied;
  final int pulledSkippedOlder;
  final int pushedSucceeded;
  final int pushedFailed;
}

/// Remote sync backend contract (Supabase or fake remote in tests).
abstract interface class SyncRemote {
  Future<List<SyncRecord>> pullSince(
    SyncEntityType entityType,
    DateTime? since,
  );

  Future<void> pushEntry(SyncQueueEntry entry);
}

/// Local storage contract (Drift or in-memory store in tests).
abstract interface class SyncLocalStore {
  Future<List<SyncQueueEntry>> getQueue();

  Future<void> removeQueueEntry(String queueId);

  Future<void> markQueueError(String queueId, int retryCount, String error);

  Future<DateTime?> getLastPulledAt(SyncEntityType entityType);

  Future<void> setLastPulledAt(SyncEntityType entityType, DateTime timestamp);

  Future<DateTime?> getLocalUpdatedAt(
    SyncEntityType entityType,
    String entityId,
  );

  Future<void> applyRemoteRecord(SyncRecord record);
}
