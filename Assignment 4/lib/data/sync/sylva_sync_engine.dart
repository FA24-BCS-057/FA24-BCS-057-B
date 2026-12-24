import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../local/sylva_local_database.dart';
import '../models/registry_metrics.dart';
import '../models/student_record.dart';
import '../remote/academic_cloud_gateway.dart';

/// Connectivity abstraction so unit/integration tests can simulate offline/online
/// transitions deterministically while production listens to `connectivity_plus`.
abstract class NetworkConnectivityAdapter {
  Future<bool> hasActiveTransport();
  Stream<bool> get onOnlineStatusChanged;
}

class ConnectivityPlusAdapter implements NetworkConnectivityAdapter {
  ConnectivityPlusAdapter([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _isConnected(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  @override
  Future<bool> hasActiveTransport() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _isConnected(results);
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<bool> get onOnlineStatusChanged {
    return _connectivity.onConnectivityChanged.map(_isConnected);
  }
}

/// Offline-first background synchronization & conflict-resolution engine.
///
/// Key guarantees:
/// 1. Local SQLite is always written first — zero data loss when offline.
/// 2. Partial failure resilience: each unsynced record syncs in isolation.
/// 3. Idempotent upserts keyed by UUID `id` — repeated syncs never duplicate rows.
/// 4. Optimistic Version + UTC Timestamp Merge conflict resolution:
///    Before pushing an edit, the engine inspects remote `version` and `updated_at`.
///    If the cloud holds a strictly newer revision, local will NOT silently overwrite it;
///    instead the newer remote version is merged locally and logged to `sync_audit_logs`.
/// 5. Soft-delete tombstones (`deleted_at`) sync cleanly to cloud PostgreSQL.
class SylvaSyncEngine {
  SylvaSyncEngine({
    required this.localDb,
    required this.cloudGateway,
    required this.connectivity,
    this.onDataChanged,
  });

  final SylvaLocalDatabase localDb;
  final AcademicCloudGateway cloudGateway;
  final NetworkConnectivityAdapter connectivity;
  final void Function()? onDataChanged;

  StreamSubscription<bool>? _connectivitySub;
  Timer? _periodicTimer;

  bool _isSyncing = false;
  bool _pendingReRun = false;
  bool _autoSyncEnabled = true;
  bool _lastKnownOnline = false;
  bool _cloudReachable = false;
  int _intervalSeconds = 30;
  DateTime? _lastSyncAt;
  String? _lastStatusMessage;

  bool get isSyncing => _isSyncing;
  bool get autoSyncEnabled => _autoSyncEnabled;
  bool get lastKnownOnline => _lastKnownOnline;
  bool get cloudReachable => _cloudReachable;
  int get intervalSeconds => _intervalSeconds;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastStatusMessage => _lastStatusMessage;

  /// Starts connectivity monitoring and the periodic background retry timer.
  Future<void> start({
    bool autoSyncEnabled = true,
    int intervalSeconds = 30,
  }) async {
    _autoSyncEnabled = autoSyncEnabled;
    _intervalSeconds = intervalSeconds;
    _lastKnownOnline = await connectivity.hasActiveTransport();

    await _connectivitySub?.cancel();
    _connectivitySub = connectivity.onOnlineStatusChanged.listen((online) {
      final becameOnline = online && !_lastKnownOnline;
      _lastKnownOnline = online;
      if (!online) {
        _cloudReachable = false;
        _lastStatusMessage = 'Offline — local SQLite mode active';
        onDataChanged?.call();
        return;
      }

      onDataChanged?.call();
      if (_autoSyncEnabled && (becameOnline || online)) {
        unawaited(
          syncPendingRecords(
            includeFailed: true,
            pullRemote: true,
            trigger: 'connectivity_restored',
          ),
        );
      }
    });

    _restartPeriodicTimer();
  }

  void updatePreferences({
    required bool autoSyncEnabled,
    required int intervalSeconds,
  }) {
    _autoSyncEnabled = autoSyncEnabled;
    _intervalSeconds = intervalSeconds;
    _restartPeriodicTimer();
    onDataChanged?.call();
  }

  void _restartPeriodicTimer() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
    if (!_autoSyncEnabled) return;

    _periodicTimer = Timer.periodic(
      Duration(seconds: _intervalSeconds),
      (_) {
        if (!_autoSyncEnabled || _isSyncing) return;
        unawaited(
          syncPendingRecords(
            includeFailed: true,
            pullRemote: false,
            trigger: 'scheduled_retry',
          ),
        );
      },
    );
  }

  /// Triggers an asynchronous background sync if auto-sync is enabled.
  void scheduleAutoSync({String trigger = 'local_mutation'}) {
    if (!_autoSyncEnabled) return;
    unawaited(
      syncPendingRecords(
        includeFailed: false,
        pullRemote: false,
        trigger: trigger,
      ),
    );
  }

  /// Probes actual cloud database health (never relying on connectivity alone).
  Future<bool> probeCloudHealth() async {
    if (!cloudGateway.isConfigured) {
      _cloudReachable = false;
      onDataChanged?.call();
      return false;
    }
    final healthy = await cloudGateway.checkHealth();
    _cloudReachable = healthy;
    onDataChanged?.call();
    return healthy;
  }

  /// Retries specifically records currently marked `failed`.
  Future<SyncBatchReport> retryFailedRecords() async {
    return syncPendingRecords(
      includeFailed: true,
      failedOnly: true,
      pullRemote: false,
      trigger: 'retry_failed',
    );
  }

  /// Synchronizes unsynced local records (creates, updates, soft-deletes) to cloud
  /// and optionally reconciles newer remote records into SQLite.
  Future<SyncBatchReport> syncPendingRecords({
    bool includeFailed = true,
    bool failedOnly = false,
    bool pullRemote = true,
    String trigger = 'manual',
  }) async {
    if (_isSyncing) {
      _pendingReRun = true;
      return SyncBatchReport(
        attempted: 0,
        synced: 0,
        conflictsResolved: 0,
        failed: 0,
        pulledFromCloud: 0,
        timestamp: DateTime.now().toUtc(),
        skippedReason: 'Sync already in progress',
      );
    }

    if (!cloudGateway.isConfigured) {
      _cloudReachable = false;
      _lastStatusMessage = 'Cloud not configured — records preserved locally';
      onDataChanged?.call();
      return SyncBatchReport(
        attempted: 0,
        synced: 0,
        conflictsResolved: 0,
        failed: 0,
        pulledFromCloud: 0,
        timestamp: DateTime.now().toUtc(),
        skippedReason: 'Cloud connection not configured',
      );
    }

    final hasTransport = await connectivity.hasActiveTransport();
    _lastKnownOnline = hasTransport;
    if (!hasTransport) {
      _cloudReachable = false;
      _lastStatusMessage = 'Offline — pending records safely queued in SQLite';
      onDataChanged?.call();
      return SyncBatchReport(
        attempted: 0,
        synced: 0,
        conflictsResolved: 0,
        failed: 0,
        pulledFromCloud: 0,
        timestamp: DateTime.now().toUtc(),
        skippedReason: 'Device offline',
      );
    }

    _isSyncing = true;
    _lastStatusMessage = 'Synchronizing with Supabase cloud...';
    onDataChanged?.call();

    int attempted = 0;
    int synced = 0;
    int conflictsResolved = 0;
    int failed = 0;
    int pulled = 0;

    try {
      final queue = failedOnly
          ? await localDb.getFailedRecords()
          : await localDb.getUnsyncedRecords(includeFailed: includeFailed);

      // Process each record independently so one error never blocks others.
      for (final localRecord in queue) {
        attempted++;
        final outcome = await _syncSingleRecord(localRecord, trigger: trigger);
        switch (outcome) {
          case _RecordSyncOutcome.synced:
            synced++;
            _cloudReachable = true;
          case _RecordSyncOutcome.conflictResolved:
            conflictsResolved++;
            synced++;
            _cloudReachable = true;
          case _RecordSyncOutcome.failed:
            failed++;
        }
        onDataChanged?.call();
      }

      // Bidirectional reconciliation for multi-device changes without overwriting local unsynced edits.
      if (pullRemote && failed == 0) {
        pulled = await _pullRemoteChanges();
        if (pulled > 0) {
          _cloudReachable = true;
        }
      } else if (queue.isEmpty) {
        _cloudReachable = await cloudGateway.checkHealth();
      }

      _lastSyncAt = DateTime.now().toUtc();
      if (failed > 0) {
        _lastStatusMessage =
            'Sync completed with $failed failure(s), $synced synced';
      } else if (conflictsResolved > 0) {
        _lastStatusMessage =
            'Synced $synced record(s) ($conflictsResolved conflict resolved)';
      } else if (synced > 0 || pulled > 0) {
        _lastStatusMessage =
            'All changes synchronized ($synced pushed, $pulled pulled)';
      } else {
        _lastStatusMessage = 'Registry is up to date with Supabase cloud';
      }

      return SyncBatchReport(
        attempted: attempted,
        synced: synced,
        conflictsResolved: conflictsResolved,
        failed: failed,
        pulledFromCloud: pulled,
        timestamp: _lastSyncAt!,
      );
    } finally {
      _isSyncing = false;
      onDataChanged?.call();
      if (_pendingReRun) {
        _pendingReRun = false;
        unawaited(
          syncPendingRecords(
            includeFailed: false,
            pullRemote: false,
            trigger: 'queued_followup',
          ),
        );
      }
    }
  }

  Future<_RecordSyncOutcome> _syncSingleRecord(
    StudentRecord localRecord, {
    required String trigger,
  }) async {
    await localDb.updateSyncState(localRecord.id, SyncState.syncing);
    onDataChanged?.call();

    try {
      // Conflict detection: inspect remote revision before pushing.
      final remoteRecord = await cloudGateway.fetchById(localRecord.id);

      if (remoteRecord != null && _isRemoteNewer(remoteRecord, localRecord)) {
        // Optimistic Version + UTC Timestamp Merge:
        // Never silently overwrite a strictly newer cloud revision.
        await localDb.upsertFromRemote(remoteRecord);
        await localDb.appendAuditLog(
          studentId: localRecord.id,
          studentName: remoteRecord.name,
          action: 'conflict_resolved',
          outcome: 'conflict',
          details:
              'Preserved newer cloud revision v${remoteRecord.version} (${remoteRecord.updatedAt.toIso8601String()}) '
              'over local v${localRecord.version} (${localRecord.updatedAt.toIso8601String()}) during $trigger sync.',
        );
        return _RecordSyncOutcome.conflictResolved;
      }

      // Idempotent upsert keyed by UUID `id` (covers create, update, and soft-delete tombstone).
      final pushed = await cloudGateway.upsertStudent(localRecord);
      await localDb.upsertFromRemote(pushed);

      final actionName = localRecord.isDeleted
          ? 'sync_delete_tombstone'
          : (remoteRecord == null ? 'sync_create' : 'sync_update');
      final detailMsg = localRecord.isDeleted
          ? 'Propagated soft-delete tombstone for ${localRecord.rollNumber} (v${localRecord.version}) to cloud.'
          : 'Synchronized ${localRecord.rollNumber} (v${localRecord.version}) to cloud via $trigger.';

      await localDb.appendAuditLog(
        studentId: localRecord.id,
        studentName: localRecord.name,
        action: actionName,
        outcome: 'success',
        details: detailMsg,
      );

      return _RecordSyncOutcome.synced;
    } on CloudSyncException catch (e) {
      if (e.kind == CloudSyncErrorKind.network ||
          e.kind == CloudSyncErrorKind.timeout) {
        _cloudReachable = false;
      }
      await localDb.updateSyncState(
        localRecord.id,
        SyncState.failed,
        lastError: e.message,
      );
      await localDb.appendAuditLog(
        studentId: localRecord.id,
        studentName: localRecord.name,
        action: 'sync_error',
        outcome: 'failed',
        details: '${e.kind.name.toUpperCase()}: ${e.message}',
      );
      return _RecordSyncOutcome.failed;
    } catch (e) {
      final msg = 'Sync failed: $e';
      await localDb.updateSyncState(
        localRecord.id,
        SyncState.failed,
        lastError: msg,
      );
      await localDb.appendAuditLog(
        studentId: localRecord.id,
        studentName: localRecord.name,
        action: 'sync_error',
        outcome: 'failed',
        details: msg,
      );
      return _RecordSyncOutcome.failed;
    }
  }

  /// Determines if remote has a strictly newer revision than local.
  bool _isRemoteNewer(StudentRecord remote, StudentRecord local) {
    if (remote.version > local.version) return true;
    if (remote.version == local.version &&
        remote.updatedAt.isAfter(local.updatedAt)) {
      return true;
    }
    return false;
  }

  /// Pulls remote rows that are absent locally or newer than local `synced` rows.
  Future<int> _pullRemoteChanges() async {
    try {
      final remoteRecords = await cloudGateway.fetchAll();
      int applied = 0;

      for (final remote in remoteRecords) {
        final local = await localDb.getStudentById(
          remote.id,
          includeDeleted: true,
        );

        if (local == null) {
          await localDb.upsertFromRemote(remote);
          applied++;
        } else if (local.syncStatus == SyncState.synced &&
            _isRemoteNewer(remote, local)) {
          await localDb.upsertFromRemote(remote);
          applied++;
        }
      }

      if (applied > 0) {
        await localDb.appendAuditLog(
          action: 'sync_pull',
          outcome: 'success',
          details: 'Hydrated $applied newer cloud record(s) into local SQLite.',
        );
      }
      return applied;
    } catch (_) {
      return 0;
    }
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    _periodicTimer?.cancel();
  }
}

enum _RecordSyncOutcome {
  synced,
  conflictResolved,
  failed,
}
