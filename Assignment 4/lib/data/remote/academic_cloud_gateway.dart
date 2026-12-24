import '../models/student_record.dart';

/// Categories of remote synchronization errors for clear diagnostics and retry handling.
enum CloudSyncErrorKind {
  unconfigured,
  network,
  timeout,
  constraint,
  server,
}

/// Structured exception thrown by [AcademicCloudGateway] implementations.
class CloudSyncException implements Exception {
  const CloudSyncException({
    required this.kind,
    required this.message,
    this.code,
  });

  final CloudSyncErrorKind kind;
  final String message;
  final String? code;

  @override
  String toString() =>
      code == null ? message : '$message (code: $code)';
}

/// Cloud database gateway abstraction enabling real Supabase PostgreSQL
/// operations in production and deterministic fakes in unit/integration tests.
abstract class AcademicCloudGateway {
  bool get isConfigured;

  String get endpointLabel;

  /// Verifies real reachability of the remote PostgreSQL `students` table.
  Future<bool> checkHealth();

  /// Fetches a single student record by UUID primary key (including tombstones).
  Future<StudentRecord?> fetchById(String id);

  /// Fetches all records from the remote `students` table for reconciliation.
  Future<List<StudentRecord>> fetchAll();

  /// Performs an idempotent upsert keyed by UUID `id` (supports create, update,
  /// and soft-delete tombstone propagation).
  Future<StudentRecord> upsertStudent(StudentRecord record);
}
