import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/cloud_config.dart';
import '../data/local/sylva_local_database.dart';
import '../data/models/registry_metrics.dart';
import '../data/models/student_record.dart';
import '../data/models/sync_audit_entry.dart';
import '../data/remote/academic_cloud_gateway.dart';
import '../data/remote/supabase_academic_remote.dart';
import '../data/sync/sylva_sync_engine.dart';

enum DirectoryPresentationMode {
  cards,
  table,
}

/// Complete reactive snapshot of the SylvaAcad 057 registrar console.
class RegistryConsoleState {
  const RegistryConsoleState({
    this.isBootstrapped = false,
    this.hasCompletedOnboarding = false,
    this.recoveredSyncCount = 0,
    this.students = const [],
    this.recentStudents = const [],
    this.metrics = RegistryMetrics.empty,
    this.auditLogs = const [],
    this.directoryFilter = const StudentQueryFilter(),
    this.searchFilter = const StudentQueryFilter(),
    this.searchResults = const [],
    this.directoryMode = DirectoryPresentationMode.cards,
    this.cloudConfig = const CloudConnectionConfig(
      url: '',
      anonKey: '',
      source: 'unconfigured',
    ),
    this.isSyncing = false,
    this.isOnline = false,
    this.cloudReachable = false,
    this.autoSyncEnabled = true,
    this.syncIntervalSeconds = 30,
    this.lastSyncAt,
    this.syncStatusMessage = 'Local SQLite ready',
    this.databasePath = '',
    this.databaseSizeBytes = 0,
  });

  final bool isBootstrapped;
  final bool hasCompletedOnboarding;
  final int recoveredSyncCount;
  final List<StudentRecord> students;
  final List<StudentRecord> recentStudents;
  final RegistryMetrics metrics;
  final List<SyncAuditEntry> auditLogs;
  final StudentQueryFilter directoryFilter;
  final StudentQueryFilter searchFilter;
  final List<StudentRecord> searchResults;
  final DirectoryPresentationMode directoryMode;
  final CloudConnectionConfig cloudConfig;
  final bool isSyncing;
  final bool isOnline;
  final bool cloudReachable;
  final bool autoSyncEnabled;
  final int syncIntervalSeconds;
  final DateTime? lastSyncAt;
  final String syncStatusMessage;
  final String databasePath;
  final int databaseSizeBytes;

  RegistryConsoleState copyWith({
    bool? isBootstrapped,
    bool? hasCompletedOnboarding,
    int? recoveredSyncCount,
    List<StudentRecord>? students,
    List<StudentRecord>? recentStudents,
    RegistryMetrics? metrics,
    List<SyncAuditEntry>? auditLogs,
    StudentQueryFilter? directoryFilter,
    StudentQueryFilter? searchFilter,
    List<StudentRecord>? searchResults,
    DirectoryPresentationMode? directoryMode,
    CloudConnectionConfig? cloudConfig,
    bool? isSyncing,
    bool? isOnline,
    bool? cloudReachable,
    bool? autoSyncEnabled,
    int? syncIntervalSeconds,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
    String? syncStatusMessage,
    String? databasePath,
    int? databaseSizeBytes,
  }) {
    return RegistryConsoleState(
      isBootstrapped: isBootstrapped ?? this.isBootstrapped,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      recoveredSyncCount: recoveredSyncCount ?? this.recoveredSyncCount,
      students: students ?? this.students,
      recentStudents: recentStudents ?? this.recentStudents,
      metrics: metrics ?? this.metrics,
      auditLogs: auditLogs ?? this.auditLogs,
      directoryFilter: directoryFilter ?? this.directoryFilter,
      searchFilter: searchFilter ?? this.searchFilter,
      searchResults: searchResults ?? this.searchResults,
      directoryMode: directoryMode ?? this.directoryMode,
      cloudConfig: cloudConfig ?? this.cloudConfig,
      isSyncing: isSyncing ?? this.isSyncing,
      isOnline: isOnline ?? this.isOnline,
      cloudReachable: cloudReachable ?? this.cloudReachable,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      syncIntervalSeconds: syncIntervalSeconds ?? this.syncIntervalSeconds,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
      syncStatusMessage: syncStatusMessage ?? this.syncStatusMessage,
      databasePath: databasePath ?? this.databasePath,
      databaseSizeBytes: databaseSizeBytes ?? this.databaseSizeBytes,
    );
  }
}

/// Overridable providers for clean dependency injection in production and tests.
final localDatabaseProvider = Provider<SylvaLocalDatabase>((ref) {
  final db = SylvaLocalDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

final connectivityAdapterProvider = Provider<NetworkConnectivityAdapter>((ref) {
  return ConnectivityPlusAdapter();
});

final cloudGatewayProvider = Provider<AcademicCloudGateway?>((ref) {
  // Null indicates default SupabaseAcademicRemote created dynamically during bootstrap.
  return null;
});

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) {
  // Null indicates default SharedPreferences.getInstance() during bootstrap.
  return null;
});

/// Navigation tab index for the main shell (0=Dashboard, 1=Directory, 2=Search, 3=Sync, 4=Settings).
final activeShellTabProvider = StateProvider<int>((ref) => 0);

final registryControllerProvider =
    StateNotifierProvider<RegistryConsoleController, RegistryConsoleState>((ref) {
  final localDb = ref.watch(localDatabaseProvider);
  final connectivity = ref.watch(connectivityAdapterProvider);
  final customCloud = ref.watch(cloudGatewayProvider);
  final customPrefs = ref.watch(sharedPreferencesProvider);

  return RegistryConsoleController(
    localDb: localDb,
    connectivity: connectivity,
    injectedCloudGateway: customCloud,
    injectedPrefs: customPrefs,
  );
});

class RegistryConsoleController extends StateNotifier<RegistryConsoleState> {
  RegistryConsoleController({
    required this.localDb,
    required this.connectivity,
    AcademicCloudGateway? injectedCloudGateway,
    SharedPreferences? injectedPrefs,
  })  : _injectedCloudGateway = injectedCloudGateway,
        _injectedPrefs = injectedPrefs,
        super(const RegistryConsoleState());

  static const String _prefOnboardingDone = 'sylva_onboarding_done';
  static const String _prefAutoSync = 'sylva_auto_sync_enabled';
  static const String _prefSyncInterval = 'sylva_sync_interval_seconds';
  static const String _prefLastSyncIso = 'sylva_last_sync_iso';

  final SylvaLocalDatabase localDb;
  final NetworkConnectivityAdapter connectivity;
  final AcademicCloudGateway? _injectedCloudGateway;
  final SharedPreferences? _injectedPrefs;

  SharedPreferences? _prefs;
  AcademicCloudGateway? _cloudGateway;
  SupabaseAcademicRemote? _supabaseRemote;
  SylvaSyncEngine? _syncEngine;
  bool _bootstrapping = false;

  SylvaSyncEngine? get syncEngine => _syncEngine;
  AcademicCloudGateway? get cloudGateway => _cloudGateway;

  /// Boots SQLite, runs crash recovery, loads settings & Supabase config,
  /// starts connectivity sync engine, and hydrates UI state.
  Future<void> bootstrap() async {
    if (state.isBootstrapped || _bootstrapping) return;
    _bootstrapping = true;

    try {
      final recovered = await localDb.initialize();
      _prefs = _injectedPrefs ?? await SharedPreferences.getInstance();

      final onboardingDone = _prefs!.getBool(_prefOnboardingDone) ?? false;
      final autoSync = _prefs!.getBool(_prefAutoSync) ?? true;
      final intervalSec = _prefs!.getInt(_prefSyncInterval) ?? 30;
      final savedLastSyncIso = _prefs!.getString(_prefLastSyncIso);
      final savedLastSync = savedLastSyncIso != null
          ? DateTime.tryParse(savedLastSyncIso)?.toUtc()
          : null;

      final cloudConfig = await CloudConnectionConfig.load(_prefs!);

      if (_injectedCloudGateway != null) {
        _cloudGateway = _injectedCloudGateway;
      } else {
        _supabaseRemote = SupabaseAcademicRemote(config: cloudConfig);
        _cloudGateway = _supabaseRemote;
      }

      _syncEngine = SylvaSyncEngine(
        localDb: localDb,
        cloudGateway: _cloudGateway!,
        connectivity: connectivity,
        onDataChanged: () {
          if (mounted) {
            refreshAll();
          }
        },
      );

      await _syncEngine!.start(
        autoSyncEnabled: autoSync,
        intervalSeconds: intervalSec,
      );

      if (!mounted) return;

      state = state.copyWith(
        isBootstrapped: true,
        hasCompletedOnboarding: onboardingDone,
        recoveredSyncCount: recovered,
        cloudConfig: cloudConfig,
        autoSyncEnabled: autoSync,
        syncIntervalSeconds: intervalSec,
        lastSyncAt: savedLastSync,
        databasePath: localDb.databasePath,
      );

      await refreshAll();

      // Probe cloud health & run initial background sync if configured and online.
      if (_cloudGateway!.isConfigured && _syncEngine!.lastKnownOnline && autoSync) {
        _syncEngine!.scheduleAutoSync(trigger: 'app_boot');
      } else if (_cloudGateway!.isConfigured) {
        await _syncEngine!.probeCloudHealth();
      }
    } finally {
      _bootstrapping = false;
    }
  }

  Future<void> refreshAll() async {
    if (!mounted) return;
    final students = await localDb.queryStudents(state.directoryFilter);
    final recent = (await localDb.queryStudents(
      const StudentQueryFilter(sortField: StudentSortField.newest),
    ))
        .take(5)
        .toList();
    final searchResults = await localDb.queryStudents(state.searchFilter);
    final metrics = await localDb.computeMetrics();
    final logs = await localDb.getAuditLogs(limit: 80);
    final sizeBytes = await localDb.getDatabaseFileSizeBytes();

    final engineLastSync = _syncEngine?.lastSyncAt;
    if (engineLastSync != null && _prefs != null) {
      await _prefs!.setString(
        _prefLastSyncIso,
        engineLastSync.toUtc().toIso8601String(),
      );
    }

    if (!mounted) return;
    state = state.copyWith(
      students: students,
      recentStudents: recent,
      searchResults: searchResults,
      metrics: metrics,
      auditLogs: logs,
      isSyncing: _syncEngine?.isSyncing ?? false,
      isOnline: _syncEngine?.lastKnownOnline ?? false,
      cloudReachable: _syncEngine?.cloudReachable ?? false,
      lastSyncAt: engineLastSync ?? state.lastSyncAt,
      syncStatusMessage: _syncEngine?.lastStatusMessage ??
          (_cloudGateway?.isConfigured == true
              ? 'Ready to sync'
              : 'Local SQLite mode (Cloud not configured)'),
      databasePath: localDb.databasePath,
      databaseSizeBytes: sizeBytes,
    );
  }

  Future<StudentRecord> enrollStudent({
    required String name,
    required String rollNumber,
    required String registrationNumber,
    required String email,
    required String phone,
    required String department,
    required int semester,
    String? address,
    String? gender,
    String? notes,
  }) async {
    final created = await localDb.insertStudent(
      name: name,
      rollNumber: rollNumber,
      registrationNumber: registrationNumber,
      email: email,
      phone: phone,
      department: department,
      semester: semester,
      address: address,
      gender: gender,
      notes: notes,
    );
    await refreshAll();
    _syncEngine?.scheduleAutoSync(trigger: 'enroll_student');
    return created;
  }

  Future<StudentRecord> updateStudent(
    StudentRecord existing, {
    required String name,
    required String rollNumber,
    required String registrationNumber,
    required String email,
    required String phone,
    required String department,
    required int semester,
    String? address,
    String? gender,
    String? notes,
  }) async {
    final updated = await localDb.updateStudent(
      existing,
      name: name,
      rollNumber: rollNumber,
      registrationNumber: registrationNumber,
      email: email,
      phone: phone,
      department: department,
      semester: semester,
      address: address,
      gender: gender,
      notes: notes,
    );
    await refreshAll();
    _syncEngine?.scheduleAutoSync(trigger: 'update_student');
    return updated;
  }

  Future<StudentRecord> deleteStudent(String id) async {
    final deleted = await localDb.softDeleteStudent(id);
    await refreshAll();
    _syncEngine?.scheduleAutoSync(trigger: 'delete_student');
    return deleted;
  }

  Future<StudentRecord?> loadStudentById(String id) {
    return localDb.getStudentById(id);
  }

  Future<void> setDirectoryFilter(StudentQueryFilter filter) async {
    state = state.copyWith(directoryFilter: filter);
    await refreshAll();
  }

  Future<void> setSearchFilter(StudentQueryFilter filter) async {
    state = state.copyWith(searchFilter: filter);
    await refreshAll();
  }

  void setDirectoryMode(DirectoryPresentationMode mode) {
    state = state.copyWith(directoryMode: mode);
  }

  Future<SyncBatchReport> triggerManualSync() async {
    final engine = _syncEngine;
    if (engine == null) {
      return SyncBatchReport(
        attempted: 0,
        synced: 0,
        conflictsResolved: 0,
        failed: 0,
        pulledFromCloud: 0,
        timestamp: DateTime.now().toUtc(),
        skippedReason: 'Sync engine not initialized',
      );
    }
    final report = await engine.syncPendingRecords(
      includeFailed: true,
      pullRemote: true,
      trigger: 'manual',
    );
    await refreshAll();
    return report;
  }

  Future<SyncBatchReport> retryFailedSyncs() async {
    final engine = _syncEngine;
    if (engine == null) {
      return SyncBatchReport(
        attempted: 0,
        synced: 0,
        conflictsResolved: 0,
        failed: 0,
        pulledFromCloud: 0,
        timestamp: DateTime.now().toUtc(),
        skippedReason: 'Sync engine not initialized',
      );
    }
    final report = await engine.retryFailedRecords();
    await refreshAll();
    return report;
  }

  Future<void> completeOnboarding() async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    await _prefs!.setBool(_prefOnboardingDone, true);
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> replayOnboarding() async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    await _prefs!.setBool(_prefOnboardingDone, false);
    state = state.copyWith(hasCompletedOnboarding: false);
  }

  Future<void> updateSyncPreferences({
    bool? autoSyncEnabled,
    int? intervalSeconds,
  }) async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    final nextAuto = autoSyncEnabled ?? state.autoSyncEnabled;
    final nextInterval = intervalSeconds ?? state.syncIntervalSeconds;

    await _prefs!.setBool(_prefAutoSync, nextAuto);
    await _prefs!.setInt(_prefSyncInterval, nextInterval);

    _syncEngine?.updatePreferences(
      autoSyncEnabled: nextAuto,
      intervalSeconds: nextInterval,
    );

    state = state.copyWith(
      autoSyncEnabled: nextAuto,
      syncIntervalSeconds: nextInterval,
    );
  }

  Future<bool> saveCloudConfiguration({
    required String url,
    required String anonKey,
  }) async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    final updated = await CloudConnectionConfig.saveOverride(
      _prefs!,
      url: url,
      anonKey: anonKey,
    );
    _supabaseRemote?.updateConfig(updated);
    state = state.copyWith(cloudConfig: updated);

    final healthy = await (_syncEngine?.probeCloudHealth() ?? Future.value(false));
    await localDb.appendAuditLog(
      action: 'cloud_config_updated',
      outcome: healthy ? 'success' : 'info',
      details: healthy
          ? 'Connected to Supabase endpoint ${updated.hostLabel}.'
          : 'Saved Supabase configuration for ${updated.hostLabel}; awaiting reachable network/table.',
    );

    if (healthy && state.autoSyncEnabled) {
      _syncEngine?.scheduleAutoSync(trigger: 'cloud_configured');
    }
    await refreshAll();
    return healthy;
  }

  Future<void> clearCloudConfiguration() async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    final fallback = await CloudConnectionConfig.clearOverride(_prefs!);
    _supabaseRemote?.updateConfig(fallback);
    state = state.copyWith(
      cloudConfig: fallback,
      cloudReachable: false,
    );
    await localDb.appendAuditLog(
      action: 'cloud_config_cleared',
      outcome: 'info',
      details: 'Cleared custom Supabase credentials; operating in local SQLite mode.',
    );
    await refreshAll();
  }

  @override
  void dispose() {
    _syncEngine?.dispose();
    super.dispose();
  }
}
