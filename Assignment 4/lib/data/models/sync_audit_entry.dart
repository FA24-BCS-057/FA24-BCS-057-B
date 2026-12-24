/// Immutable audit entry recorded in the local `sync_audit_logs` SQLite table.
class SyncAuditEntry {
  const SyncAuditEntry({
    required this.id,
    this.studentId,
    this.studentName,
    required this.action,
    required this.outcome,
    required this.details,
    required this.createdAt,
  });

  final String id;
  final String? studentId;
  final String? studentName;
  final String action; // e.g. create_local, sync_push, conflict_resolved, delete_tombstone, recovery
  final String outcome; // 'success', 'pending', 'conflict', 'failed', 'info'
  final String details;
  final DateTime createdAt;

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'student_id': studentId,
      'student_name': studentName,
      'action': action,
      'outcome': outcome,
      'details': details,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory SyncAuditEntry.fromSqliteMap(Map<String, Object?> map) {
    return SyncAuditEntry(
      id: map['id'] as String,
      studentId: map['student_id'] as String?,
      studentName: map['student_name'] as String?,
      action: (map['action'] as String?) ?? 'sync',
      outcome: (map['outcome'] as String?) ?? 'info',
      details: (map['details'] as String?) ?? '',
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
    );
  }
}
