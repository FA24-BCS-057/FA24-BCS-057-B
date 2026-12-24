import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/botanical_palette.dart';
import '../../data/models/sync_audit_entry.dart';
import '../../state/registry_providers.dart';

/// Screen 9: SyncMonitorView
/// Synchronization Dashboard displaying Pending, Syncing, Synced, and Failed
/// counters, Last Sync timestamp, Manual Sync & Retry Failed Sync controls,
/// and a Vertical Synchronization Audit Timeline with expandable event details.
class SyncMonitorView extends ConsumerWidget {
  const SyncMonitorView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registryControllerProvider);
    final controller = ref.read(registryControllerProvider.notifier);
    final metrics = state.metrics;
    final theme = Theme.of(context);
    final timeFmt = DateFormat('dd MMM yyyy • hh:mm:ss a');

    return RefreshIndicator(
      color: BotanicalPalette.pinePrimary,
      onRefresh: () => controller.triggerManualSync(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          // Cloud Status & Action Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  BotanicalPalette.pineDeep,
                  BotanicalPalette.pinePrimary,
                  Color(0xFF1D543B),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        state.isSyncing
                            ? Icons.sync_rounded
                            : (state.cloudReachable
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded),
                        color: BotanicalPalette.champagneGold,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cloud Sync Coordinator',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.syncStatusMessage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.84),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: BotanicalPalette.champagneGold.withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: BotanicalPalette.champagneGold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.lastSyncAt != null
                              ? 'Last Synced: ${timeFmt.format(state.lastSyncAt!.toLocal())}'
                              : 'Last Synced: Not synced with cloud yet',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.92),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('btn_manual_sync_now'),
                        style: FilledButton.styleFrom(
                          backgroundColor: BotanicalPalette.champagneGold,
                          foregroundColor: BotanicalPalette.pineDeep,
                        ),
                        onPressed: state.isSyncing
                            ? null
                            : () async {
                                final report =
                                    await controller.triggerManualSync();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      report.skippedReason ??
                                          'Manual sync finished: ${report.synced} synced, ${report.failed} failed.',
                                    ),
                                  ),
                                );
                              },
                        icon: state.isSyncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: BotanicalPalette.pineDeep,
                                ),
                              )
                            : const Icon(Icons.sync_rounded, size: 18),
                        label: Text(
                          state.isSyncing ? 'Syncing...' : 'Manual Sync',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('btn_retry_failed_sync'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withOpacity(0.42),
                          ),
                        ),
                        onPressed: state.isSyncing
                            ? null
                            : () async {
                                final report =
                                    await controller.retryFailedSyncs();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      report.skippedReason ??
                                          (report.attempted == 0
                                              ? 'No failed records to retry.'
                                              : 'Retried ${report.attempted} record(s): ${report.synced} recovered, ${report.failed} failed.'),
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: const Text('Retry Failed'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4 Status Counters Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.75,
            children: [
              _StatusStatCard(
                label: 'Pending',
                count: metrics.pendingCount,
                color: BotanicalPalette.syncPending,
                bgColor: BotanicalPalette.syncPendingBg,
                icon: Icons.hourglass_top_rounded,
              ),
              _StatusStatCard(
                label: 'Syncing',
                count: metrics.syncingCount,
                color: BotanicalPalette.syncSyncing,
                bgColor: BotanicalPalette.syncSyncingBg,
                icon: Icons.sync_rounded,
              ),
              _StatusStatCard(
                label: 'Synced',
                count: metrics.syncedCount,
                color: BotanicalPalette.syncSynced,
                bgColor: BotanicalPalette.syncSyncedBg,
                icon: Icons.check_circle_outline_rounded,
              ),
              _StatusStatCard(
                label: 'Failed',
                count: metrics.failedCount,
                color: BotanicalPalette.syncFailed,
                bgColor: BotanicalPalette.syncFailedBg,
                icon: Icons.error_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Conflict Policy Banner
          Card(
            color: BotanicalPalette.sagePanel,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: BotanicalPalette.pinePrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Conflict Policy: Optimistic Version + UTC Timestamp Merge. Idempotent UUID upserts prevent duplicate rows and never silently overwrite newer cloud revisions.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: BotanicalPalette.inkDark,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Vertical Audit Timeline Header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Synchronization Audit Timeline',
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${state.auditLogs.length} events',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (state.auditLogs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.timeline_rounded,
                      size: 36,
                      color: BotanicalPalette.inkSubtle,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No synchronization events recorded yet',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Local creations, edits, tombstones, conflicts, and cloud sync batches appear here chronologically.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(state.auditLogs.length, (index) {
              final entry = state.auditLogs[index];
              final isLast = index == state.auditLogs.length - 1;
              return _VerticalTimelineTile(
                entry: entry,
                isLast: isLast,
              );
            }),
        ],
      ),
    );
  }
}

class _StatusStatCard extends StatelessWidget {
  const _StatusStatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  final String label;
  final int count;
  final Color color;
  final Color bgColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalTimelineTile extends StatelessWidget {
  const _VerticalTimelineTile({
    required this.entry,
    required this.isLast,
  });

  final SyncAuditEntry entry;
  final bool isLast;

  Color get _dotColor {
    switch (entry.outcome) {
      case 'success':
        return BotanicalPalette.syncSynced;
      case 'failed':
        return BotanicalPalette.syncFailed;
      case 'conflict':
        return BotanicalPalette.champagneGold;
      case 'pending':
        return BotanicalPalette.syncPending;
      default:
        return BotanicalPalette.sageEmerald;
    }
  }

  IconData get _icon {
    switch (entry.outcome) {
      case 'success':
        return Icons.check_rounded;
      case 'failed':
        return Icons.priority_high_rounded;
      case 'conflict':
        return Icons.merge_type_rounded;
      case 'pending':
        return Icons.schedule_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = DateFormat('MMM dd, HH:mm:ss');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Vertical Timeline Stem & Node
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: _dotColor.withOpacity(0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: _dotColor, width: 1.8),
                  ),
                  child: Icon(_icon, size: 12, color: _dotColor),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: BotanicalPalette.sageBorder,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Right Expandable Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.studentName != null &&
                                    entry.studentName!.isNotEmpty
                                ? '${entry.action.replaceAll('_', ' ').toUpperCase()} • ${entry.studentName}'
                                : entry.action.replaceAll('_', ' ').toUpperCase(),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 12.5,
                              color: BotanicalPalette.inkDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      fmt.format(entry.createdAt.toLocal()),
                      style: theme.textTheme.bodySmall,
                    ),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          entry.details,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: BotanicalPalette.inkMuted,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
