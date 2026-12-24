import 'student_record.dart';

/// Department distribution slice for the Botanical Donut Chart.
class DepartmentShare {
  const DepartmentShare({
    required this.department,
    required this.count,
  });

  final String department;
  final int count;
}

/// Real-time SQLite metrics backing the Dashboard and Sync Monitor screens.
class RegistryMetrics {
  const RegistryMetrics({
    required this.totalStudents,
    required this.activeStudents,
    required this.deletedTombstones,
    required this.recentlyAddedCount,
    required this.totalDepartments,
    required this.departmentShares,
    required this.semesterCounts,
    required this.pendingCount,
    required this.syncingCount,
    required this.syncedCount,
    required this.failedCount,
  });

  final int totalStudents;
  final int activeStudents;
  final int deletedTombstones;
  final int recentlyAddedCount;
  final int totalDepartments;
  final List<DepartmentShare> departmentShares;
  final Map<int, int> semesterCounts;
  final int pendingCount;
  final int syncingCount;
  final int syncedCount;
  final int failedCount;

  int get unsyncedCount => pendingCount + syncingCount + failedCount;

  double get syncHealthRatio {
    final total = pendingCount + syncingCount + syncedCount + failedCount;
    if (total == 0) return 1.0;
    return syncedCount / total;
  }

  static const RegistryMetrics empty = RegistryMetrics(
    totalStudents: 0,
    activeStudents: 0,
    deletedTombstones: 0,
    recentlyAddedCount: 0,
    totalDepartments: 0,
    departmentShares: [],
    semesterCounts: {},
    pendingCount: 0,
    syncingCount: 0,
    syncedCount: 0,
    failedCount: 0,
  );
}

enum StudentSortField {
  newest('Newest First'),
  nameAsc('Name (A–Z)'),
  rollAsc('Roll Number'),
  semesterAsc('Semester'),
  updatedDesc('Recently Updated');

  const StudentSortField(this.label);

  final String label;
}

/// Query filter state shared by StudentDirectoryView and DirectorySearchView.
class StudentQueryFilter {
  const StudentQueryFilter({
    this.searchQuery = '',
    this.department,
    this.semester,
    this.syncStatus,
    this.sortField = StudentSortField.newest,
  });

  final String searchQuery;
  final String? department;
  final int? semester;
  final SyncState? syncStatus;
  final StudentSortField sortField;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      department != null ||
      semester != null ||
      syncStatus != null;

  StudentQueryFilter copyWith({
    String? searchQuery,
    String? department,
    bool clearDepartment = false,
    int? semester,
    bool clearSemester = false,
    SyncState? syncStatus,
    bool clearSyncStatus = false,
    StudentSortField? sortField,
  }) {
    return StudentQueryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      department: clearDepartment ? null : (department ?? this.department),
      semester: clearSemester ? null : (semester ?? this.semester),
      syncStatus: clearSyncStatus ? null : (syncStatus ?? this.syncStatus),
      sortField: sortField ?? this.sortField,
    );
  }
}

/// Result summary emitted after a synchronization cycle completes.
class SyncBatchReport {
  const SyncBatchReport({
    required this.attempted,
    required this.synced,
    required this.conflictsResolved,
    required this.failed,
    required this.pulledFromCloud,
    required this.timestamp,
    this.skippedReason,
  });

  final int attempted;
  final int synced;
  final int conflictsResolved;
  final int failed;
  final int pulledFromCloud;
  final DateTime timestamp;
  final String? skippedReason;

  bool get hadErrors => failed > 0;
}
