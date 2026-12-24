import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/registry_metrics.dart';
import '../../data/models/student_record.dart';
import '../../state/registry_providers.dart';
import '../widgets/department_donut_chart.dart';
import '../widgets/executive_ribbon_banner.dart';
import '../widgets/sync_status_badge.dart';
import 'enroll_student_view.dart';
import 'student_profile_view.dart';

/// Screen 3: RegistrarDashboardView
/// Executive botanical overview backed 100% by real SQLite metrics, featuring:
/// - Top Executive Ribbon Banner (Cloud Health, Sync Progress, Quick Actions)
/// - KPI Cards (Total Students, Active Students, Recently Added, Departments)
/// - Sync Queue Counters (Pending, Synced, Failed)
/// - Department Distribution Donut Chart + Semester Matrix Pills
/// - Recent Student Records & Global Search entry
class RegistrarDashboardView extends ConsumerWidget {
  const RegistrarDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registryControllerProvider);
    final controller = ref.read(registryControllerProvider.notifier);
    final metrics = state.metrics;
    final theme = Theme.of(context);

    return RefreshIndicator(
      color: BotanicalPalette.pinePrimary,
      onRefresh: () async {
        await controller.triggerManualSync();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          ExecutiveRibbonBanner(
            state: state,
            onEnrollTap: () => _openEnroll(context),
            onSyncNowTap: () async {
              final report = await controller.triggerManualSync();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    report.skippedReason ??
                        'Sync complete: ${report.synced} synced, ${report.failed} failed.',
                  ),
                ),
              );
            },
            onOpenSearchTap: () {
              ref.read(activeShellTabProvider.notifier).state = 2;
            },
          ),
          const SizedBox(height: 18),

          // Global Search Shortcut Bar
          InkWell(
            key: const Key('dashboard_global_search_entry'),
            onTap: () => ref.read(activeShellTabProvider.notifier).state = 2,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: BotanicalPalette.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: BotanicalPalette.sageBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: BotanicalPalette.sageEmerald,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Search registry by Name, Roll No, or Registration No...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: BotanicalPalette.inkSubtle,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: BotanicalPalette.sagePanel,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Filter',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: BotanicalPalette.pinePrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Primary SQLite Metric Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 680 ? 4 : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: crossAxisCount == 4 ? 1.45 : 1.55,
                children: [
                  _MetricTile(
                    label: 'Total Records',
                    value: '${metrics.totalStudents}',
                    caption: metrics.deletedTombstones > 0
                        ? '${metrics.deletedTombstones} archived'
                        : 'All SQLite rows',
                    icon: Icons.folder_shared_outlined,
                    tint: BotanicalPalette.pinePrimary,
                  ),
                  _MetricTile(
                    label: 'Active Students',
                    value: '${metrics.activeStudents}',
                    caption: 'Currently enrolled',
                    icon: Icons.school_outlined,
                    tint: BotanicalPalette.sageEmerald,
                  ),
                  _MetricTile(
                    label: 'Recently Added',
                    value: '${metrics.recentlyAddedCount}',
                    caption: 'Past 7 days',
                    icon: Icons.auto_awesome_outlined,
                    tint: BotanicalPalette.champagneGold,
                  ),
                  _MetricTile(
                    label: 'Departments',
                    value: '${metrics.totalDepartments}',
                    caption: 'Active faculties',
                    icon: Icons.account_balance_outlined,
                    tint: BotanicalPalette.sageLeaf,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Sync Queue Snapshot Strip
          Card(
            color: BotanicalPalette.sagePanel,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.sync_alt_rounded,
                        size: 18,
                        color: BotanicalPalette.pinePrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Synchronization Queue',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: BotanicalPalette.pinePrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          ref.read(activeShellTabProvider.notifier).state = 3;
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 32),
                        ),
                        child: const Text('Open Monitor'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SyncCounterPill(
                          label: 'Synced',
                          count: metrics.syncedCount,
                          color: BotanicalPalette.syncSynced,
                          bgColor: BotanicalPalette.syncSyncedBg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SyncCounterPill(
                          label: 'Pending',
                          count: metrics.pendingCount + metrics.syncingCount,
                          color: BotanicalPalette.syncPending,
                          bgColor: BotanicalPalette.syncPendingBg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SyncCounterPill(
                          label: 'Failed',
                          count: metrics.failedCount,
                          color: BotanicalPalette.syncFailed,
                          bgColor: BotanicalPalette.syncFailedBg,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Department Distribution Donut Chart Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Department Distribution',
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tap slice to filter',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DepartmentDonutChart(
                    shares: metrics.departmentShares,
                    totalActive: metrics.activeStudents,
                    onDepartmentTap: (department) {
                      controller.setDirectoryFilter(
                        StudentQueryFilter(department: department),
                      );
                      ref.read(activeShellTabProvider.notifier).state = 1;
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Semester Matrix Pills Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Semester Matrix',
                        style: theme.textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Text(
                        'Active distribution',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AcademicConstants.semesters.map((sem) {
                      final count = metrics.semesterCounts[sem] ?? 0;
                      final hasStudents = count > 0;
                      return InkWell(
                        onTap: () {
                          controller.setDirectoryFilter(
                            StudentQueryFilter(semester: sem),
                          );
                          ref.read(activeShellTabProvider.notifier).state = 1;
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: hasStudents
                                ? BotanicalPalette.sagePanel
                                : BotanicalPalette.parchmentBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: hasStudents
                                  ? BotanicalPalette.sageEmerald
                                      .withOpacity(0.45)
                                  : BotanicalPalette.warmDivider,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sem $sem',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: hasStudents
                                      ? BotanicalPalette.pinePrimary
                                      : BotanicalPalette.inkSubtle,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: hasStudents
                                      ? BotanicalPalette.pinePrimary
                                      : BotanicalPalette.warmDivider,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$count',
                                  style: TextStyle(
                                    color: hasStudents
                                        ? Colors.white
                                        : BotanicalPalette.inkMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Recent Student Records Section
          Row(
            children: [
              Text(
                'Recent Enrollments',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  ref.read(activeShellTabProvider.notifier).state = 1;
                },
                child: const Text('View Directory'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (state.recentStudents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: BotanicalPalette.sagePanel,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1_outlined,
                        color: BotanicalPalette.pinePrimary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No students enrolled yet',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add your first student offline or online. Every entry is immediately persisted to SQLite.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => _openEnroll(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Enroll First Student'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.recentStudents.map(
              (student) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecentStudentTile(
                  student: student,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            StudentProfileView(studentId: student.id),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openEnroll(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EnrollStudentView()),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.tint,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: BotanicalPalette.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: tint.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: tint),
                ),
              ],
            ),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: BotanicalPalette.pinePrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              caption,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncCounterPill extends StatelessWidget {
  const _SyncCounterPill({
    required this.label,
    required this.count,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final int count;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentStudentTile extends StatelessWidget {
  const _RecentStudentTile({
    required this.student,
    required this.onTap,
  });

  final StudentRecord student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: BotanicalPalette.pinePrimary,
                child: Text(
                  student.initials,
                  style: const TextStyle(
                    color: BotanicalPalette.champagneGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${student.rollNumber} • ${student.department} (Sem ${student.semester})',
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SyncStatusBadge(status: student.syncStatus, compact: true),
            ],
          ),
        ),
      ),
    );
  }
}
