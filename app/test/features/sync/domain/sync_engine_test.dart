import 'package:consistently/features/sync/domain/sync_engine.dart';
import 'package:consistently/features/sync/domain/sync_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeLocalStore implements SyncLocalStore {
  final List<SyncQueueEntry> queue = <SyncQueueEntry>[];
  final Map<String, SyncRecord> rows = <String, SyncRecord>{};
  final Map<SyncEntityType, DateTime> watermarks = <SyncEntityType, DateTime>{};
  final List<String> events = <String>[];

  String _key(SyncEntityType t, String id) => '${t.name}:$id';

  @override
  Future<void> applyRemoteRecord(SyncRecord record) async {
    rows[_key(record.entityType, record.entityId)] = record;
    events.add('apply:${record.entityId}');
  }

  @override
  Future<DateTime?> getLastPulledAt(SyncEntityType entityType) async =>
      watermarks[entityType];

  @override
  Future<DateTime?> getLocalUpdatedAt(
    SyncEntityType entityType,
    String entityId,
  ) async => rows[_key(entityType, entityId)]?.updatedAt;

  @override
  Future<List<SyncQueueEntry>> getQueue() async =>
      List<SyncQueueEntry>.from(queue);

  @override
  Future<void> markQueueError(
    String queueId,
    int retryCount,
    String error,
  ) async {
    final idx = queue.indexWhere((SyncQueueEntry e) => e.id == queueId);
    if (idx == -1) return;
    final old = queue[idx];
    queue[idx] = SyncQueueEntry(
      id: old.id,
      entityType: old.entityType,
      entityId: old.entityId,
      operation: old.operation,
      payload: old.payload,
      retryCount: retryCount,
      lastError: error,
    );
  }

  @override
  Future<void> removeQueueEntry(String queueId) async {
    queue.removeWhere((SyncQueueEntry e) => e.id == queueId);
  }

  @override
  Future<void> setLastPulledAt(
    SyncEntityType entityType,
    DateTime timestamp,
  ) async {
    watermarks[entityType] = timestamp;
  }
}

class _FakeRemote implements SyncRemote {
  final List<SyncRecord> pullRecords = <SyncRecord>[];
  final List<String> pushedIds = <String>[];
  final Set<String> failQueueIds = <String>{};
  final List<String> events = <String>[];

  @override
  Future<List<SyncRecord>> pullSince(
    SyncEntityType entityType,
    DateTime? since,
  ) async {
    events.add('pull:${entityType.name}');
    return pullRecords
        .where(
          (SyncRecord r) =>
              r.entityType == entityType &&
              (since == null || r.updatedAt.isAfter(since)),
        )
        .toList();
  }

  @override
  Future<void> pushEntry(SyncQueueEntry entry) async {
    events.add('push:${entry.id}');
    if (failQueueIds.contains(entry.id)) {
      throw StateError('Simulated remote failure');
    }
    pushedIds.add(entry.id);
  }
}

void main() {
  test('disabled feature flag safely skips remote pull and push', () async {
    final local = _FakeLocalStore();
    final remote = _FakeRemote();
    final engine = SyncEngine(
      localStore: local,
      remote: remote,
      enabled: false,
    );

    final result = await engine.syncNow();
    expect(result.skippedBecauseDisabled, isTrue);
    expect(remote.events, isEmpty);
  });

  test(
    'executes pull-then-push with LWW and soft-delete propagation',
    () async {
      final local = _FakeLocalStore();
      final remote = _FakeRemote();

      // Seed local: h1 is NEWER locally; h2 is OLDER locally.
      local.rows['habits:h1'] = SyncRecord(
        entityType: SyncEntityType.habits,
        entityId: 'h1',
        updatedAt: DateTime.utc(2026, 12, 20, 12),
        data: const <String, Object?>{'name': 'Local Newer'},
      );
      local.rows['habits:h2'] = SyncRecord(
        entityType: SyncEntityType.habits,
        entityId: 'h2',
        updatedAt: DateTime.utc(2026, 12, 20, 8),
        data: const <String, Object?>{'name': 'Local Older'},
      );

      // Remote has older h1 (must skip) and soft-deleted newer h2 (must apply).
      remote.pullRecords.addAll(<SyncRecord>[
        SyncRecord(
          entityType: SyncEntityType.habits,
          entityId: 'h1',
          updatedAt: DateTime.utc(2026, 12, 20, 10),
          data: const <String, Object?>{'name': 'Remote Older'},
        ),
        SyncRecord(
          entityType: SyncEntityType.habits,
          entityId: 'h2',
          updatedAt: DateTime.utc(2026, 12, 20, 14),
          deletedAt: DateTime.utc(2026, 12, 20, 14),
          data: const <String, Object?>{'name': 'Remote Deleted'},
        ),
      ]);

      local.queue.add(
        const SyncQueueEntry(
          id: 'q1',
          entityType: SyncEntityType.habits,
          entityId: 'h1',
          operation: SyncOperation.upsert,
          payload: <String, Object?>{'name': 'Local Newer'},
        ),
      );

      final engine = SyncEngine(
        localStore: local,
        remote: remote,
        enabled: true,
      );
      final result = await engine.syncNow();

      expect(result.pulledApplied, 1);
      expect(result.pulledSkippedOlder, 1);
      expect(result.pushedSucceeded, 1);
      expect(local.rows['habits:h1']?.data['name'], 'Local Newer');
      expect(local.rows['habits:h2']?.deletedAt, isNotNull);
      expect(local.queue, isEmpty);
      expect(remote.events.last, 'push:q1');
    },
  );

  test(
    'isolates failed queue item and advances retryCount with backoff',
    () async {
      final local = _FakeLocalStore();
      final remote = _FakeRemote()..failQueueIds.add('q-bad');

      local.queue.addAll(const <SyncQueueEntry>[
        SyncQueueEntry(
          id: 'q-bad',
          entityType: SyncEntityType.habits,
          entityId: 'h1',
          operation: SyncOperation.upsert,
          payload: <String, Object?>{},
        ),
        SyncQueueEntry(
          id: 'q-good',
          entityType: SyncEntityType.habits,
          entityId: 'h2',
          operation: SyncOperation.upsert,
          payload: <String, Object?>{},
        ),
      ]);

      final engine = SyncEngine(
        localStore: local,
        remote: remote,
        enabled: true,
      );
      final result = await engine.syncNow();

      expect(result.pushedSucceeded, 1);
      expect(result.pushedFailed, 1);
      expect(remote.pushedIds, <String>['q-good']);
      expect(local.queue.single.id, 'q-bad');
      expect(local.queue.single.retryCount, 1);
      expect(
        local.queue.single.lastError,
        contains('Simulated remote failure'),
      );

      expect(SyncEngine.backoffForRetry(1), const Duration(seconds: 5));
      expect(SyncEngine.backoffForRetry(2), const Duration(seconds: 15));
      expect(SyncEngine.backoffForRetry(99), const Duration(minutes: 5));
    },
  );
}
