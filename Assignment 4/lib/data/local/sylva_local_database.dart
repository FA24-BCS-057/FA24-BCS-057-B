import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/academic_constants.dart';
import '../models/registry_metrics.dart';
import '../models/student_record.dart';
import '../models/sync_audit_entry.dart';
import 'sylva_sqlite_platform_stub.dart'
    if (dart.library.io) 'sylva_sqlite_platform_io.dart' as platform_sqlite;

/// Local offline-first SQLite repository for SylvaAcad 057.
/// Uses `sqflite` on Android/iOS, `sqflite_common_ffi` on Desktop/Tests,
/// and persistent `SharedPreferences` JSON storage when previewed on Web (`kIsWeb`).
class SylvaLocalDatabase {
  SylvaLocalDatabase({
    this.customDbPath,
    this.useInMemoryForTests = false,
  });

  final String? customDbPath;
  final bool useInMemoryForTests;

  static const int _schemaVersion = 1;
  static const Uuid _uuid = Uuid();
  static const String _webStudentsKey = 'sylva_057_web_students_v1';
  static const String _webLogsKey = 'sylva_057_web_logs_v1';

  Database? _database;
  String? _resolvedPath;

  bool _webInitialized = false;
  final Map<String, StudentRecord> _webStudents = <String, StudentRecord>{};
  final List<SyncAuditEntry> _webLogs = <SyncAuditEntry>[];

  bool get isOpen =>
      kIsWeb ? _webInitialized : (_database?.isOpen ?? false);
  String get databasePath => kIsWeb
      ? 'browser_local_storage://${AcademicConstants.localDatabaseName}'
      : (_resolvedPath ?? customDbPath ?? AcademicConstants.localDatabaseName);

  Future<void> _ensureWebLoaded() async {
    if (_webInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final studentsRaw = prefs.getString(_webStudentsKey);
    if (studentsRaw != null && studentsRaw.isNotEmpty) {
      final list = jsonDecode(studentsRaw) as List<dynamic>;
      for (final item in list) {
        final rec = StudentRecord.fromSqliteMap(
          Map<String, Object?>.from(item as Map),
        );
        _webStudents[rec.id] = rec;
      }
    }
    final logsRaw = prefs.getString(_webLogsKey);
    if (logsRaw != null && logsRaw.isNotEmpty) {
      final list = jsonDecode(logsRaw) as List<dynamic>;
      for (final item in list) {
        _webLogs.add(
          SyncAuditEntry.fromSqliteMap(Map<String, Object?>.from(item as Map)),
        );
      }
    }
    _webInitialized = true;
  }

  Future<void> _persistWeb() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webStudentsKey,
      jsonEncode(_webStudents.values.map((e) => e.toSqliteMap()).toList()),
    );
    await prefs.setString(
      _webLogsKey,
      jsonEncode(_webLogs.map((e) => e.toSqliteMap()).toList()),
    );
  }

  Future<Database> _ensureDb() async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    await initialize();
    return _database!;
  }

  /// Opens SQLite, configures schema & partial unique indexes, and recovers
  /// any records left in `syncing` status from an interrupted session.
  Future<int> initialize() async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      return recoverInterruptedSyncs();
    }

    if (_database != null && _database!.isOpen) {
      return 0;
    }

    final factory = platform_sqlite.resolveSqliteFactory(
      useInMemoryForTests: useInMemoryForTests,
    );

    if (useInMemoryForTests) {
      _resolvedPath = inMemoryDatabasePath;
    } else if (customDbPath != null) {
      _resolvedPath = customDbPath!;
    } else {
      final dbDir = await factory.getDatabasesPath();
      _resolvedPath = p.join(dbDir, AcademicConstants.localDatabaseName);
    }

    _database = await factory.openDatabase(
      _resolvedPath!,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onCreate: _onCreate,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );

    return recoverInterruptedSyncs();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE students (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        roll_number TEXT NOT NULL,
        registration_number TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        department TEXT NOT NULL,
        semester INTEGER NOT NULL,
        address TEXT,
        gender TEXT,
        notes TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        last_error TEXT,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_students_active_roll
      ON students (LOWER(roll_number))
      WHERE deleted_at IS NULL
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_students_active_reg
      ON students (LOWER(registration_number))
      WHERE deleted_at IS NULL
    ''');

    await db.execute('''
      CREATE INDEX idx_students_sync_status
      ON students (sync_status)
    ''');

    await db.execute('''
      CREATE TABLE sync_audit_logs (
        id TEXT PRIMARY KEY,
        student_id TEXT,
        student_name TEXT,
        action TEXT,
        outcome TEXT,
        details TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_sync_audit_created
      ON sync_audit_logs (created_at DESC)
    ''');
  }

  Future<int> recoverInterruptedSyncs() async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      var recovered = 0;
      for (final id in _webStudents.keys.toList()) {
        final s = _webStudents[id]!;
        if (s.syncStatus == SyncState.syncing) {
          _webStudents[id] = s.copyWith(
            syncStatus: SyncState.pending,
            lastError:
                'Recovered after interrupted sync session; queued for retry.',
          );
          recovered++;
        }
      }
      if (recovered > 0) {
        await appendAuditLog(
          action: 'crash_recovery',
          outcome: 'info',
          details:
              'Recovered $recovered interrupted syncing record(s) back to pending queue on boot.',
        );
        await _persistWeb();
      }
      return recovered;
    }

    final db = await _ensureDb();
    final recovered = await db.update(
      'students',
      {
        'sync_status': SyncState.pending.value,
        'last_error':
            'Recovered after interrupted sync session; queued for retry.',
      },
      where: 'sync_status = ?',
      whereArgs: [SyncState.syncing.value],
    );

    if (recovered > 0) {
      await appendAuditLog(
        action: 'crash_recovery',
        outcome: 'info',
        details:
            'Recovered $recovered interrupted syncing record(s) back to pending queue on boot.',
      );
    }
    return recovered;
  }

  Future<bool> hasDuplicateRollNumber(
    String rollNumber, {
    String? excludeId,
  }) async {
    final clean = rollNumber.trim();
    if (kIsWeb) {
      await _ensureWebLoaded();
      final lower = clean.toLowerCase();
      return _webStudents.values.any(
        (s) =>
            !s.isDeleted &&
            s.rollNumber.trim().toLowerCase() == lower &&
            s.id != excludeId,
      );
    }
    final db = await _ensureDb();
    final rows = await db.query(
      'students',
      columns: ['id'],
      where: excludeId == null
          ? 'LOWER(roll_number) = LOWER(?) AND deleted_at IS NULL'
          : 'LOWER(roll_number) = LOWER(?) AND deleted_at IS NULL AND id != ?',
      whereArgs: excludeId == null ? [clean] : [clean, excludeId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> hasDuplicateRegistrationNumber(
    String registrationNumber, {
    String? excludeId,
  }) async {
    final clean = registrationNumber.trim();
    if (kIsWeb) {
      await _ensureWebLoaded();
      final lower = clean.toLowerCase();
      return _webStudents.values.any(
        (s) =>
            !s.isDeleted &&
            s.registrationNumber.trim().toLowerCase() == lower &&
            s.id != excludeId,
      );
    }
    final db = await _ensureDb();
    final rows = await db.query(
      'students',
      columns: ['id'],
      where: excludeId == null
          ? 'LOWER(registration_number) = LOWER(?) AND deleted_at IS NULL'
          : 'LOWER(registration_number) = LOWER(?) AND deleted_at IS NULL AND id != ?',
      whereArgs: excludeId == null ? [clean] : [clean, excludeId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<StudentRecord> insertStudent({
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
    String? overrideId,
    DateTime? timestamp,
  }) async {
    final cleanRoll = rollNumber.trim();
    final cleanReg = registrationNumber.trim();

    if (await hasDuplicateRollNumber(cleanRoll)) {
      throw DuplicateStudentException(
        field: 'roll_number',
        message:
            'Roll Number "$cleanRoll" is already assigned to an active student.',
      );
    }
    if (await hasDuplicateRegistrationNumber(cleanReg)) {
      throw DuplicateStudentException(
        field: 'registration_number',
        message:
            'Registration Number "$cleanReg" is already assigned to an active student.',
      );
    }

    final now = (timestamp ?? DateTime.now()).toUtc();
    final record = StudentRecord(
      id: overrideId ?? _uuid.v4(),
      name: name.trim(),
      rollNumber: cleanRoll,
      registrationNumber: cleanReg,
      email: email.trim(),
      phone: phone.trim(),
      department: department.trim(),
      semester: semester,
      address: _normalizeOptional(address),
      gender: _normalizeOptional(gender),
      notes: _normalizeOptional(notes),
      version: 1,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncState.pending,
      lastError: null,
      deletedAt: null,
    );

    if (kIsWeb) {
      await _ensureWebLoaded();
      _webStudents[record.id] = record;
      await _persistWeb();
    } else {
      final db = await _ensureDb();
      try {
        await db.insert(
          'students',
          record.toSqliteMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      } on DatabaseException catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('roll_number') || msg.contains('active_roll')) {
          throw DuplicateStudentException(
            field: 'roll_number',
            message: 'Roll Number "$cleanRoll" already exists.',
          );
        }
        if (msg.contains('registration_number') || msg.contains('active_reg')) {
          throw DuplicateStudentException(
            field: 'registration_number',
            message: 'Registration Number "$cleanReg" already exists.',
          );
        }
        rethrow;
      }
    }

    await appendAuditLog(
      studentId: record.id,
      studentName: record.name,
      action: 'enroll_local',
      outcome: 'pending',
      details:
          'Saved ${record.rollNumber} (${record.department}, Sem ${record.semester}) locally. Queued for cloud sync.',
    );

    return record;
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
    DateTime? timestamp,
  }) async {
    final cleanRoll = rollNumber.trim();
    final cleanReg = registrationNumber.trim();

    if (await hasDuplicateRollNumber(cleanRoll, excludeId: existing.id)) {
      throw DuplicateStudentException(
        field: 'roll_number',
        message:
            'Roll Number "$cleanRoll" is already assigned to another active student.',
      );
    }
    if (await hasDuplicateRegistrationNumber(cleanReg, excludeId: existing.id)) {
      throw DuplicateStudentException(
        field: 'registration_number',
        message:
            'Registration Number "$cleanReg" is already assigned to another active student.',
      );
    }

    final now = (timestamp ?? DateTime.now()).toUtc();
    final updated = existing.copyWith(
      name: name.trim(),
      rollNumber: cleanRoll,
      registrationNumber: cleanReg,
      email: email.trim(),
      phone: phone.trim(),
      department: department.trim(),
      semester: semester,
      address: _normalizeOptional(address),
      clearAddress: _normalizeOptional(address) == null,
      gender: _normalizeOptional(gender),
      clearGender: _normalizeOptional(gender) == null,
      notes: _normalizeOptional(notes),
      clearNotes: _normalizeOptional(notes) == null,
      version: existing.version + 1,
      updatedAt: now,
      syncStatus: SyncState.pending,
      clearLastError: true,
    );

    if (kIsWeb) {
      await _ensureWebLoaded();
      _webStudents[existing.id] = updated;
      await _persistWeb();
    } else {
      final db = await _ensureDb();
      await db.update(
        'students',
        updated.toSqliteMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }

    await appendAuditLog(
      studentId: updated.id,
      studentName: updated.name,
      action: 'update_local',
      outcome: 'pending',
      details:
          'Updated record locally to v${updated.version} (${updated.rollNumber}). Queued for cloud sync.',
    );

    return updated;
  }

  Future<StudentRecord> softDeleteStudent(
    String id, {
    DateTime? timestamp,
  }) async {
    final existing = await getStudentById(id, includeDeleted: true);
    if (existing == null) {
      throw StateError('Student record $id does not exist.');
    }

    final now = (timestamp ?? DateTime.now()).toUtc();
    final tombstoned = existing.copyWith(
      version: existing.version + 1,
      updatedAt: now,
      deletedAt: now,
      syncStatus: SyncState.pending,
      clearLastError: true,
    );

    if (kIsWeb) {
      await _ensureWebLoaded();
      _webStudents[id] = tombstoned;
      await _persistWeb();
    } else {
      final db = await _ensureDb();
      await db.update(
        'students',
        tombstoned.toSqliteMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    await appendAuditLog(
      studentId: tombstoned.id,
      studentName: tombstoned.name,
      action: 'delete_tombstone',
      outcome: 'pending',
      details:
          'Marked ${tombstoned.rollNumber} as soft-deleted (v${tombstoned.version}). Tombstone queued for cloud sync.',
    );

    return tombstoned;
  }

  Future<StudentRecord?> getStudentById(
    String id, {
    bool includeDeleted = false,
  }) async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      final match = _webStudents[id];
      if (match == null) return null;
      if (!includeDeleted && match.isDeleted) return null;
      return match;
    }
    final db = await _ensureDb();
    final rows = await db.query(
      'students',
      where: includeDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return StudentRecord.fromSqliteMap(rows.first);
  }

  Future<List<StudentRecord>> queryStudents(StudentQueryFilter filter) async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      Iterable<StudentRecord> list =
          _webStudents.values.where((s) => !s.isDeleted);
      final q = filter.searchQuery.trim().toLowerCase();
      if (q.isNotEmpty) {
        list = list.where(
          (s) =>
              s.name.toLowerCase().contains(q) ||
              s.rollNumber.toLowerCase().contains(q) ||
              s.registrationNumber.toLowerCase().contains(q) ||
              s.email.toLowerCase().contains(q) ||
              s.department.toLowerCase().contains(q),
        );
      }
      if (filter.department != null && filter.department!.isNotEmpty) {
        list = list.where((s) => s.department == filter.department);
      }
      if (filter.semester != null) {
        list = list.where((s) => s.semester == filter.semester);
      }
      if (filter.syncStatus != null) {
        list = list.where((s) => s.syncStatus == filter.syncStatus);
      }
      final result = list.toList();
      switch (filter.sortField) {
        case StudentSortField.newest:
          result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        case StudentSortField.nameAsc:
          result.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        case StudentSortField.rollAsc:
          result.sort(
            (a, b) => a.rollNumber
                .toLowerCase()
                .compareTo(b.rollNumber.toLowerCase()),
          );
        case StudentSortField.semesterAsc:
          result.sort((a, b) {
            final cmp = a.semester.compareTo(b.semester);
            return cmp != 0
                ? cmp
                : a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });
        case StudentSortField.updatedDesc:
          result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      }
      return result;
    }

    final db = await _ensureDb();
    final whereClauses = <String>['deleted_at IS NULL'];
    final args = <Object?>[];

    final query = filter.searchQuery.trim();
    if (query.isNotEmpty) {
      final like = '%$query%';
      whereClauses.add(
        '(name LIKE ? OR roll_number LIKE ? OR registration_number LIKE ? OR email LIKE ? OR department LIKE ?)',
      );
      args.addAll([like, like, like, like, like]);
    }

    if (filter.department != null && filter.department!.isNotEmpty) {
      whereClauses.add('department = ?');
      args.add(filter.department);
    }

    if (filter.semester != null) {
      whereClauses.add('semester = ?');
      args.add(filter.semester);
    }

    if (filter.syncStatus != null) {
      whereClauses.add('sync_status = ?');
      args.add(filter.syncStatus!.value);
    }

    final orderBy = switch (filter.sortField) {
      StudentSortField.newest => 'created_at DESC',
      StudentSortField.nameAsc => 'LOWER(name) ASC',
      StudentSortField.rollAsc => 'LOWER(roll_number) ASC',
      StudentSortField.semesterAsc => 'semester ASC, LOWER(name) ASC',
      StudentSortField.updatedDesc => 'updated_at DESC',
    };

    final rows = await db.query(
      'students',
      where: whereClauses.join(' AND '),
      whereArgs: args,
      orderBy: orderBy,
    );

    return rows.map(StudentRecord.fromSqliteMap).toList();
  }

  Future<List<StudentRecord>> getUnsyncedRecords({
    bool includeFailed = true,
  }) async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      final list = _webStudents.values.where((s) {
        if (includeFailed) {
          return s.syncStatus == SyncState.pending ||
              s.syncStatus == SyncState.failed;
        }
        return s.syncStatus == SyncState.pending;
      }).toList()
        ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
      return list;
    }
    final db = await _ensureDb();
    final statuses = includeFailed
        ? [SyncState.pending.value, SyncState.failed.value]
        : [SyncState.pending.value];
    final placeholders = List.filled(statuses.length, '?').join(', ');
    final rows = await db.query(
      'students',
      where: 'sync_status IN ($placeholders)',
      whereArgs: statuses,
      orderBy: 'updated_at ASC',
    );
    return rows.map(StudentRecord.fromSqliteMap).toList();
  }

  Future<List<StudentRecord>> getFailedRecords() async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      final list = _webStudents.values
          .where((s) => s.syncStatus == SyncState.failed)
          .toList()
        ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
      return list;
    }
    final db = await _ensureDb();
    final rows = await db.query(
      'students',
      where: 'sync_status = ?',
      whereArgs: [SyncState.failed.value],
      orderBy: 'updated_at ASC',
    );
    return rows.map(StudentRecord.fromSqliteMap).toList();
  }

  Future<void> updateSyncState(
    String id,
    SyncState status, {
    String? lastError,
  }) async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      final existing = _webStudents[id];
      if (existing != null) {
        _webStudents[id] = existing.copyWith(
          syncStatus: status,
          lastError: lastError,
          clearLastError: lastError == null,
        );
        await _persistWeb();
      }
      return;
    }
    final db = await _ensureDb();
    await db.update(
      'students',
      {
        'sync_status': status.value,
        'last_error': lastError,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> upsertFromRemote(StudentRecord remoteRecord) async {
    final syncedRecord = remoteRecord.copyWith(
      syncStatus: SyncState.synced,
      clearLastError: true,
    );
    if (kIsWeb) {
      await _ensureWebLoaded();
      _webStudents[syncedRecord.id] = syncedRecord;
      await _persistWeb();
      return;
    }
    final db = await _ensureDb();
    await db.insert(
      'students',
      syncedRecord.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<RegistryMetrics> computeMetrics() async {
    final List<StudentRecord> allRecords;
    if (kIsWeb) {
      await _ensureWebLoaded();
      allRecords = _webStudents.values.toList();
    } else {
      final db = await _ensureDb();
      final rows = await db.query('students');
      allRecords = rows.map(StudentRecord.fromSqliteMap).toList();
    }

    final nowUtc = DateTime.now().toUtc();
    final recentCutoff = nowUtc.subtract(const Duration(days: 7));

    int activeCount = 0;
    int tombstoneCount = 0;
    int recentCount = 0;
    int pendingCount = 0;
    int syncingCount = 0;
    int syncedCount = 0;
    int failedCount = 0;

    final deptCounts = <String, int>{};
    final semCounts = <int, int>{};

    for (final record in allRecords) {
      switch (record.syncStatus) {
        case SyncState.pending:
          pendingCount++;
        case SyncState.syncing:
          syncingCount++;
        case SyncState.synced:
          syncedCount++;
        case SyncState.failed:
          failedCount++;
      }

      if (record.isDeleted) {
        tombstoneCount++;
        continue;
      }

      activeCount++;
      if (!record.createdAt.isBefore(recentCutoff)) {
        recentCount++;
      }
      deptCounts[record.department] = (deptCounts[record.department] ?? 0) + 1;
      semCounts[record.semester] = (semCounts[record.semester] ?? 0) + 1;
    }

    final shares = deptCounts.entries
        .map((e) => DepartmentShare(department: e.key, count: e.value))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return RegistryMetrics(
      totalStudents: allRecords.length,
      activeStudents: activeCount,
      deletedTombstones: tombstoneCount,
      recentlyAddedCount: recentCount,
      totalDepartments: deptCounts.length,
      departmentShares: shares,
      semesterCounts: semCounts,
      pendingCount: pendingCount,
      syncingCount: syncingCount,
      syncedCount: syncedCount,
      failedCount: failedCount,
    );
  }

  Future<SyncAuditEntry> appendAuditLog({
    String? studentId,
    String? studentName,
    required String action,
    required String outcome,
    required String details,
    DateTime? timestamp,
  }) async {
    final entry = SyncAuditEntry(
      id: _uuid.v4(),
      studentId: studentId,
      studentName: studentName,
      action: action,
      outcome: outcome,
      details: details,
      createdAt: (timestamp ?? DateTime.now()).toUtc(),
    );
    if (kIsWeb) {
      await _ensureWebLoaded();
      _webLogs.insert(0, entry);
      await _persistWeb();
      return entry;
    }
    final db = await _ensureDb();
    await db.insert(
      'sync_audit_logs',
      entry.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry;
  }

  Future<List<SyncAuditEntry>> getAuditLogs({int limit = 100}) async {
    if (kIsWeb) {
      await _ensureWebLoaded();
      final sorted = _webLogs.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sorted.take(limit).toList();
    }
    final db = await _ensureDb();
    final rows = await db.query(
      'sync_audit_logs',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(SyncAuditEntry.fromSqliteMap).toList();
  }

  Future<int> getDatabaseFileSizeBytes() async {
    if (kIsWeb || useInMemoryForTests || _resolvedPath == null) return 0;
    return platform_sqlite.readFileLengthSafe(_resolvedPath!);
  }

  Future<void> close() async {
    if (kIsWeb) return;
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  String? _normalizeOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
