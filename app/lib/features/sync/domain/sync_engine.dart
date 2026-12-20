import 'sync_models.dart';

/// Pure-Dart pull-then-push sync engine with LWW conflict resolution,
/// soft-delete propagation, error isolation, and exponential backoff.
class SyncEngine {
  SyncEngine({
    required SyncLocalStore localStore,
    required SyncRemote remote,
    required this.enabled,
  }) : _localStore = localStore,
       _remote = remote;

  final SyncLocalStore _localStore;
  final SyncRemote _remote;
  final bool enabled;

  static const List<Duration> _backoffSteps = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(minutes: 2),
    Duration(minutes: 5),
  ];

  /// Returns exponential backoff delay for [retryCount] (capped at 5 minutes).
  static Duration backoffForRetry(int retryCount) {
    if (retryCount <= 0) return _backoffSteps.first;
    final idx = retryCount - 1;
    if (idx >= _backoffSteps.length) return _backoffSteps.last;
    return _backoffSteps[idx];
  }

  /// Runs a single pull-then-push cycle.
  ///
  /// When [enabled] is `false`, returns immediately without touching remote.
  Future<SyncCycleResult> syncNow() async {
    if (!enabled) {
      return const SyncCycleResult.disabled();
    }

    var pulledApplied = 0;
    var pulledSkippedOlder = 0;

    // 1. PULL phase (per entity type, advancing watermark only after apply).
    for (final entityType in SyncEntityType.values) {
      final since = await _localStore.getLastPulledAt(entityType);
      final remoteRecords = await _remote.pullSince(entityType, since);

      DateTime? newestTimestamp = since;
      for (final record in remoteRecords) {
        final localUpdatedAt = await _localStore.getLocalUpdatedAt(
          record.entityType,
          record.entityId,
        );

        final shouldApply =
            localUpdatedAt == null ||
            record.updatedAt.toUtc().isAfter(localUpdatedAt.toUtc());

        if (shouldApply) {
          await _localStore.applyRemoteRecord(record);
          pulledApplied++;
        } else {
          pulledSkippedOlder++;
        }

        if (newestTimestamp == null ||
            record.updatedAt.toUtc().isAfter(newestTimestamp.toUtc())) {
          newestTimestamp = record.updatedAt.toUtc();
        }
      }

      if (newestTimestamp != null) {
        await _localStore.setLastPulledAt(entityType, newestTimestamp);
      }
    }

    // 2. PUSH phase (isolates individual failures so queue keeps moving).
    var pushedSucceeded = 0;
    var pushedFailed = 0;
    final queue = await _localStore.getQueue();

    for (final entry in queue) {
      try {
        await _remote.pushEntry(entry);
        await _localStore.removeQueueEntry(entry.id);
        pushedSucceeded++;
      } catch (err) {
        await _localStore.markQueueError(
          entry.id,
          entry.retryCount + 1,
          err.toString(),
        );
        pushedFailed++;
      }
    }

    return SyncCycleResult(
      skippedBecauseDisabled: false,
      pulledApplied: pulledApplied,
      pulledSkippedOlder: pulledSkippedOlder,
      pushedSucceeded: pushedSucceeded,
      pushedFailed: pushedFailed,
    );
  }
}
