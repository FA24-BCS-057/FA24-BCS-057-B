import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:sylva_acad_057/data/local/sylva_local_database.dart';
import 'package:sylva_acad_057/data/models/registry_metrics.dart';
import 'package:sylva_acad_057/data/models/student_record.dart';
import 'package:sylva_acad_057/data/remote/academic_cloud_gateway.dart';
import 'package:sylva_acad_057/data/sync/sylva_sync_engine.dart';
import 'package:sylva_acad_057/main.dart';
import 'package:sylva_acad_057/state/registry_providers.dart';

/// Deterministic in-memory cloud gateway for testing real SQLite + SyncEngine
/// behavior under online, offline, flaky, conflict, and idempotent scenarios.
class FakeAcademicCloudGateway implements AcademicCloudGateway {
  final Map<String, StudentRecord> remoteStore = {};
  bool configured = true;
  bool shouldFailNextUpsert = false;
  Set<String> failingIds = {};
  int upsertCalls = 0;

  @override
  bool get isConfigured => configured;

  @override
  String get endpointLabel => 'fake-supabase.local';

  @override
  Future<bool> checkHealth() async => configured && !shouldFailNextUpsert;

  @override
  Future<StudentRecord?> fetchById(String id) async {
    if (shouldFailNextUpsert || failingIds.contains(id)) {
      throw const CloudSyncException(
        kind: CloudSyncErrorKind.network,
        message: 'Simulated cloud server unreachable.',
      );
    }
    return remoteStore[id];
  }

  @override
  Future<List<StudentRecord>> fetchAll() async {
    if (shouldFailNextUpsert) {
      throw const CloudSyncException(
        kind: CloudSyncErrorKind.network,
        message: 'Simulated cloud server unreachable.',
      );
    }
    return remoteStore.values.toList();
  }

  @override
  Future<StudentRecord> upsertStudent(StudentRecord record) async {
    upsertCalls++;
    if (shouldFailNextUpsert || failingIds.contains(record.id)) {
      throw const CloudSyncException(
        kind: CloudSyncErrorKind.server,
        message: 'Simulated transient 503 error during upsert.',
        code: '503',
      );
    }
    final stored = record.copyWith(
      syncStatus: SyncState.synced,
      clearLastError: true,
    );
    remoteStore[record.id] = stored;
    return stored;
  }
}

/// Deterministic connectivity controller for offline -> reconnection tests.
class FakeConnectivityAdapter implements NetworkConnectivityAdapter {
  FakeConnectivityAdapter({bool initiallyOnline = true})
      : _online = initiallyOnline;

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void setOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  Future<bool> hasActiveTransport() async => _online;

  @override
  Stream<bool> get onOnlineStatusChanged => _controller.stream;

  Future<void> dispose() => _controller.close();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('SylvaAcad 057 — Local SQLite CRUD & Duplicate Prevention', () {
    late SylvaLocalDatabase db;

    setUp(() async {
      db = SylvaLocalDatabase(useInMemoryForTests: true);
      await db.initialize();
    });

    tearDown(() async {
      await db.close();
    });

    test('Add, view, search, filter, update, and soft-delete student', () async {
      final created = await db.insertStudent(
        name: 'Samiya Tariq',
        rollNumber: 'FA24-BCS-057',
        registrationNumber: 'REG-2024-057',
        email: 'samiya@comsats.edu.pk',
        phone: '+92 300 1112233',
        department: 'Computer Science',
        semester: 4,
        gender: 'Female',
        address: 'Vehari Campus',
        notes: 'Dean Honor List',
      );

      expect(created.syncStatus, SyncState.pending);
      expect(created.version, 1);

      final fetched = await db.getStudentById(created.id);
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Samiya Tariq');
      expect(fetched.initials, 'ST');

      // Search by roll number & filter by department/semester
      final byRoll = await db.queryStudents(
        const StudentQueryFilter(searchQuery: '057'),
      );
      expect(byRoll.length, 1);

      final byDeptAndSem = await db.queryStudents(
        const StudentQueryFilter(
          department: 'Computer Science',
          semester: 4,
        ),
      );
      expect(byDeptAndSem.length, 1);

      final wrongDept = await db.queryStudents(
        const StudentQueryFilter(department: 'Mathematics'),
      );
      expect(wrongDept, isEmpty);

      // Update student locally
      final updated = await db.updateStudent(
        fetched,
        name: 'Samiya Tariq Khan',
        rollNumber: 'FA24-BCS-057',
        registrationNumber: 'REG-2024-057',
        email: 'samiya.khan@comsats.edu.pk',
        phone: '+92 300 1112233',
        department: 'Computer Science',
        semester: 5,
      );
      expect(updated.version, 2);
      expect(updated.semester, 5);
      expect(updated.syncStatus, SyncState.pending);

      // Soft-delete student (tombstone)
      final deleted = await db.softDeleteStudent(updated.id);
      expect(deleted.isDeleted, isTrue);
      expect(deleted.version, 3);
      expect(deleted.syncStatus, SyncState.pending);

      // Hidden from active queries, preserved in tombstones
      expect(await db.getStudentById(updated.id), isNull);
      final withDeleted = await db.getStudentById(
        updated.id,
        includeDeleted: true,
      );
      expect(withDeleted, isNotNull);
      expect(withDeleted!.isDeleted, isTrue);
    });

    test('Prevents duplicate Roll Number and Registration Number (case-insensitive)',
        () async {
      await db.insertStudent(
        name: 'Ayesha Malik',
        rollNumber: 'FA24-BCS-010',
        registrationNumber: 'REG-2024-010',
        email: 'ayesha@comsats.edu.pk',
        phone: '+92 301 2223344',
        department: 'Software Engineering',
        semester: 3,
      );

      // Duplicate roll number (different casing)
      await expectLater(
        () => db.insertStudent(
          name: 'Another Student',
          rollNumber: 'fa24-bcs-010',
          registrationNumber: 'REG-2024-999',
          email: 'other@comsats.edu.pk',
          phone: '+92 301 9998877',
          department: 'Computer Science',
          semester: 3,
        ),
        throwsA(
          isA<DuplicateStudentException>()
              .having((e) => e.field, 'field', 'roll_number'),
        ),
      );

      // Duplicate registration number (different casing)
      await expectLater(
        () => db.insertStudent(
          name: 'Another Student',
          rollNumber: 'FA24-BCS-999',
          registrationNumber: 'reg-2024-010',
          email: 'other2@comsats.edu.pk',
          phone: '+92 301 9998877',
          department: 'Computer Science',
          semester: 3,
        ),
        throwsA(
          isA<DuplicateStudentException>()
              .having((e) => e.field, 'field', 'registration_number'),
        ),
      );
    });
  });

  group('SylvaAcad 057 — Offline-First Sync, Retry, Recovery & Conflicts', () {
    late SylvaLocalDatabase db;
    late FakeAcademicCloudGateway cloud;
    late FakeConnectivityAdapter connectivity;
    late SylvaSyncEngine engine;

    setUp(() async {
      db = SylvaLocalDatabase(useInMemoryForTests: true);
      await db.initialize();
      cloud = FakeAcademicCloudGateway();
      connectivity = FakeConnectivityAdapter(initiallyOnline: false);
      engine = SylvaSyncEngine(
        localDb: db,
        cloudGateway: cloud,
        connectivity: connectivity,
      );
      await engine.start(autoSyncEnabled: true, intervalSeconds: 300);
    });

    tearDown(() async {
      await engine.dispose();
      await connectivity.dispose();
      await db.close();
    });

    test('Offline CRUD queues locally and auto-syncs when internet reconnects',
        () async {
      final created = await db.insertStudent(
        name: 'Bilal Ahmed',
        rollNumber: 'FA24-BCS-042',
        registrationNumber: 'REG-2024-042',
        email: 'bilal@comsats.edu.pk',
        phone: '+92 321 4455667',
        department: 'Artificial Intelligence',
        semester: 4,
      );

      // Sync while offline skips safely without losing local data
      final offlineReport = await engine.syncPendingRecords();
      expect(offlineReport.skippedReason, 'Device offline');
      expect((await db.getStudentById(created.id))!.syncStatus, SyncState.pending);
      expect(cloud.remoteStore, isEmpty);

      // Reconnect internet -> auto-sync fires automatically
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      final afterSync = await db.getStudentById(created.id);
      expect(afterSync!.syncStatus, SyncState.synced);
      expect(cloud.remoteStore[created.id]?.name, 'Bilal Ahmed');
    });

    test('Handles partial failures and recovers via Retry Failed Sync', () async {
      connectivity.setOnline(true);
      final s1 = await db.insertStudent(
        name: 'Hira Noor',
        rollNumber: 'FA24-BCS-011',
        registrationNumber: 'REG-2024-011',
        email: 'hira@comsats.edu.pk',
        phone: '+92 333 1231231',
        department: 'Data Science',
        semester: 2,
      );
      final s2 = await db.insertStudent(
        name: 'Usman Raza',
        rollNumber: 'FA24-BCS-012',
        registrationNumber: 'REG-2024-012',
        email: 'usman@comsats.edu.pk',
        phone: '+92 333 4564564',
        department: 'Data Science',
        semester: 2,
      );

      // Fail only s1; s2 must still succeed!
      cloud.failingIds = {s1.id};
      final firstRun = await engine.syncPendingRecords(pullRemote: false);
      expect(firstRun.synced, 1);
      expect(firstRun.failed, 1);
      expect((await db.getStudentById(s1.id))!.syncStatus, SyncState.failed);
      expect((await db.getStudentById(s2.id))!.syncStatus, SyncState.synced);

      // Clear outage & run Retry Failed Sync
      cloud.failingIds = {};
      final retryRun = await engine.retryFailedRecords();
      expect(retryRun.attempted, 1);
      expect(retryRun.synced, 1);
      expect(retryRun.failed, 0);
      expect((await db.getStudentById(s1.id))!.syncStatus, SyncState.synced);
    });

    test('Idempotent sync never creates duplicate rows on repeated sync runs',
        () async {
      connectivity.setOnline(true);
      final student = await db.insertStudent(
        name: 'Zainab Fatima',
        rollNumber: 'FA24-BCS-088',
        registrationNumber: 'REG-2024-088',
        email: 'zainab@comsats.edu.pk',
        phone: '+92 300 8889900',
        department: 'Computer Science',
        semester: 6,
      );

      await engine.syncPendingRecords();
      await engine.syncPendingRecords();
      await db.updateSyncState(student.id, SyncState.pending);
      await engine.syncPendingRecords();

      expect(cloud.remoteStore.length, 1);
      final allLocal = await db.queryStudents(const StudentQueryFilter());
      expect(allLocal.length, 1);
    });

    test('Conflict resolution preserves newer cloud revision without silent overwrite',
        () async {
      connectivity.setOnline(true);
      final baseTime = DateTime.utc(2026, 12, 1, 10, 0, 0);

      final localStudent = await db.insertStudent(
        name: 'Hamza Local Draft',
        rollNumber: 'FA24-BCS-077',
        registrationNumber: 'REG-2024-077',
        email: 'hamza@comsats.edu.pk',
        phone: '+92 300 7777777',
        department: 'Software Engineering',
        semester: 4,
        timestamp: baseTime,
      );

      // Cloud already holds a newer revision (v3, later timestamp)
      cloud.remoteStore[localStudent.id] = localStudent.copyWith(
        name: 'Hamza Cloud Authoritative',
        semester: 5,
        version: 3,
        updatedAt: baseTime.add(const Duration(hours: 2)),
        syncStatus: SyncState.synced,
      );

      final report = await engine.syncPendingRecords(pullRemote: false);
      expect(report.conflictsResolved, 1);

      // Newer cloud data preserved locally and in cloud!
      final merged = await db.getStudentById(localStudent.id);
      expect(merged!.name, 'Hamza Cloud Authoritative');
      expect(merged.semester, 5);
      expect(merged.version, 3);
      expect(merged.syncStatus, SyncState.synced);

      final logs = await db.getAuditLogs();
      expect(logs.any((l) => l.outcome == 'conflict'), isTrue);
    });

    test('Propagates soft-delete tombstone to Supabase cloud', () async {
      connectivity.setOnline(true);
      final student = await db.insertStudent(
        name: 'Omar Farooq',
        rollNumber: 'FA24-BCS-033',
        registrationNumber: 'REG-2024-033',
        email: 'omar@comsats.edu.pk',
        phone: '+92 300 3334445',
        department: 'Electrical Engineering',
        semester: 7,
      );

      await engine.syncPendingRecords();
      expect(cloud.remoteStore[student.id]!.isDeleted, isFalse);

      await db.softDeleteStudent(student.id);
      await engine.syncPendingRecords();

      expect(cloud.remoteStore[student.id]!.isDeleted, isTrue);
      final localDeleted = await db.getStudentById(
        student.id,
        includeDeleted: true,
      );
      expect(localDeleted!.syncStatus, SyncState.synced);
    });

    test('Preserves pending & interrupted syncing records across app restarts',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('sylva_restart_');
      final dbPath = p.join(tempDir.path, 'restart_test.db');

      try {
        // Session 1: Insert pending record + simulate crash during syncing
        final session1Db = SylvaLocalDatabase(customDbPath: dbPath);
        await session1Db.initialize();
        final s = await session1Db.insertStudent(
          name: 'Nadia Restart Check',
          rollNumber: 'FA24-BCS-091',
          registrationNumber: 'REG-2024-091',
          email: 'nadia@comsats.edu.pk',
          phone: '+92 300 9191919',
          department: 'Mathematics',
          semester: 2,
        );
        await session1Db.updateSyncState(s.id, SyncState.syncing);
        await session1Db.close();

        // Session 2: Reopen DB — interrupted `syncing` recovers back to `pending`
        final session2Db = SylvaLocalDatabase(customDbPath: dbPath);
        final recovered = await session2Db.initialize();
        expect(recovered, 1);

        final reloaded = await session2Db.getStudentById(s.id);
        expect(reloaded, isNotNull);
        expect(reloaded!.syncStatus, SyncState.pending);

        // Now sync completes cleanly
        final restartConn = FakeConnectivityAdapter(initiallyOnline: true);
        final restartEngine = SylvaSyncEngine(
          localDb: session2Db,
          cloudGateway: cloud,
          connectivity: restartConn,
        );
        final report = await restartEngine.syncPendingRecords();
        expect(report.synced, 1);
        expect(
          (await session2Db.getStudentById(s.id))!.syncStatus,
          SyncState.synced,
        );

        await restartEngine.dispose();
        await restartConn.dispose();
        await session2Db.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('SylvaAcad 057 — Widget & UI Flows', () {
    testWidgets(
      'Renders Dashboard, enrolls a student, switches Card/Table mode, and opens Sync Monitor',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'sylva_onboarding_done': true,
          'sylva_auto_sync_enabled': false,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = SylvaLocalDatabase(useInMemoryForTests: true);
        final cloud = FakeAcademicCloudGateway();
        final conn = FakeConnectivityAdapter(initiallyOnline: true);

        final container = ProviderContainer(
          overrides: [
            localDatabaseProvider.overrideWithValue(db),
            cloudGatewayProvider.overrideWithValue(cloud),
            connectivityAdapterProvider.overrideWithValue(conn),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );

        await tester.runAsync(() async {
          await db.initialize();
          await container.read(registryControllerProvider.notifier).bootstrap();
        });

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const SylvaAcadApp(skipSplash: true),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));

          // Dashboard displays SylvaAcad 057 & Department Distribution
          expect(find.text('SylvaAcad 057'), findsAtLeastNWidgets(1));
          await tester.drag(
            find.byType(ListView).first,
            const Offset(0, -350),
          );
          await tester.pump();
          expect(find.text('Department Distribution'), findsAtLeastNWidgets(1));

          // Tap Enroll FAB -> Fill form -> Save
          await tester.tap(find.byKey(const Key('fab_enroll_student')));
          await tester.pumpAndSettle();
          expect(find.text('Enroll New Student'), findsOneWidget);

          await tester.enterText(
            find.byKey(const Key('field_full_name')),
            'Samiya Tariq',
          );
          await tester.enterText(
            find.byKey(const Key('field_roll_number')),
            'FA24-BCS-057',
          );
          await tester.enterText(
            find.byKey(const Key('field_registration_number')),
            'REG-2024-057',
          );
          await tester.enterText(
            find.byKey(const Key('field_email')),
            'samiya@comsats.edu.pk',
          );
          await tester.enterText(
            find.byKey(const Key('field_phone')),
            '+92 300 5700570',
          );

          await tester.drag(find.byType(ListView).last, const Offset(0, -650));
          await tester.pumpAndSettle();

          await tester.runAsync(() async {
            await tester.tap(find.byKey(const Key('btn_save_student')));
            await Future<void>.delayed(const Duration(milliseconds: 180));
          });
          await tester.pumpAndSettle();

          // Navigate to Students tab & toggle Cards -> Ledger Table
          await tester.tap(find.text('Students'));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('directory_cards_list')), findsOneWidget);
          expect(find.text('Samiya Tariq'), findsOneWidget);

          await tester.tap(find.byIcon(Icons.table_rows_outlined));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('directory_ledger_table')), findsOneWidget);

          // Navigate to Sync Monitor tab
          await tester.tap(find.text('Sync').last);
          await tester.pumpAndSettle();
          expect(find.text('Cloud Sync Coordinator'), findsOneWidget);
          expect(find.text('Synchronization Audit Timeline'), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            container.dispose();
            await conn.dispose();
            await db.close();
          });
        }
      },
    );
  });
}
