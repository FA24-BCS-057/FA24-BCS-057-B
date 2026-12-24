/// Synchronization lifecycle state for a local student record.
enum SyncState {
  pending('pending', 'Pending'),
  syncing('syncing', 'Syncing'),
  synced('synced', 'Synced'),
  failed('failed', 'Failed');

  const SyncState(this.value, this.label);

  final String value;
  final String label;

  static SyncState fromValue(String? raw) {
    for (final state in SyncState.values) {
      if (state.value == raw) return state;
    }
    return SyncState.pending;
  }
}

/// Core immutable academic student record shared across SQLite and Supabase.
class StudentRecord {
  const StudentRecord({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.registrationNumber,
    required this.email,
    required this.phone,
    required this.department,
    required this.semester,
    this.address,
    this.gender,
    this.notes,
    this.version = 1,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncState.pending,
    this.lastError,
    this.deletedAt,
  });

  final String id;
  final String name;
  final String rollNumber;
  final String registrationNumber;
  final String email;
  final String phone;
  final String department;
  final int semester;
  final String? address;
  final String? gender;
  final String? notes;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncState syncStatus;
  final String? lastError;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  bool get isActive => deletedAt == null;

  /// Two-letter monogram for avatar badges.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'ST';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  StudentRecord copyWith({
    String? id,
    String? name,
    String? rollNumber,
    String? registrationNumber,
    String? email,
    String? phone,
    String? department,
    int? semester,
    String? address,
    bool clearAddress = false,
    String? gender,
    bool clearGender = false,
    String? notes,
    bool clearNotes = false,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncState? syncStatus,
    String? lastError,
    bool clearLastError = false,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return StudentRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      rollNumber: rollNumber ?? this.rollNumber,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      address: clearAddress ? null : (address ?? this.address),
      gender: clearGender ? null : (gender ?? this.gender),
      notes: clearNotes ? null : (notes ?? this.notes),
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'name': name,
      'roll_number': rollNumber,
      'registration_number': registrationNumber,
      'email': email,
      'phone': phone,
      'department': department,
      'semester': semester,
      'address': address,
      'gender': gender,
      'notes': notes,
      'version': version,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_status': syncStatus.value,
      'last_error': lastError,
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
    };
  }

  factory StudentRecord.fromSqliteMap(Map<String, Object?> map) {
    return StudentRecord(
      id: map['id'] as String,
      name: map['name'] as String,
      rollNumber: map['roll_number'] as String,
      registrationNumber: map['registration_number'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      department: map['department'] as String,
      semester: (map['semester'] as num).toInt(),
      address: map['address'] as String?,
      gender: map['gender'] as String?,
      notes: map['notes'] as String?,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
      syncStatus: SyncState.fromValue(map['sync_status'] as String?),
      lastError: map['last_error'] as String?,
      deletedAt: map['deleted_at'] != null
          ? DateTime.parse(map['deleted_at'] as String).toUtc()
          : null,
    );
  }

  /// Supabase PostgreSQL payload (excludes local-only sync_status & last_error).
  Map<String, dynamic> toRemoteMap() {
    return {
      'id': id,
      'name': name,
      'roll_number': rollNumber,
      'registration_number': registrationNumber,
      'email': email,
      'phone': phone,
      'department': department,
      'semester': semester,
      'address': address,
      'gender': gender,
      'notes': notes,
      'version': version,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
    };
  }

  factory StudentRecord.fromRemoteMap(Map<String, dynamic> map) {
    return StudentRecord(
      id: map['id'] as String,
      name: map['name'] as String,
      rollNumber: map['roll_number'] as String,
      registrationNumber: map['registration_number'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      department: map['department'] as String,
      semester: (map['semester'] as num).toInt(),
      address: map['address'] as String?,
      gender: map['gender'] as String?,
      notes: map['notes'] as String?,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
      syncStatus: SyncState.synced,
      lastError: null,
      deletedAt: map['deleted_at'] != null
          ? DateTime.parse(map['deleted_at'] as String).toUtc()
          : null,
    );
  }
}

/// Typed exception raised when roll_number or registration_number collides
/// with an existing active record in local SQLite.
class DuplicateStudentException implements Exception {
  const DuplicateStudentException({
    required this.field,
    required this.message,
  });

  final String field; // 'roll_number' or 'registration_number'
  final String message;

  @override
  String toString() => message;
}
