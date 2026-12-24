import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';

/// Top Executive Ribbon Banner on the Dashboard displaying live Cloud Health,
/// Synchronization Progress bar, and Quick Action pill buttons.
class ExecutiveRibbonBanner extends StatelessWidget {
  const ExecutiveRibbonBanner({
    super.key,
    required this.state,
    required this.onEnrollTap,
    required this.onSyncNowTap,
    required this.onOpenSearchTap,
  });

  final RegistryConsoleState state;
  final VoidCallback onEnrollTap;
  final VoidCallback onSyncNowTap;
  final VoidCallback onOpenSearchTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metrics = state.metrics;

    final (healthLabel, healthColor, healthIcon) = _resolveCloudHealth(state);
    final syncPercent = (metrics.syncHealthRatio * 100).round();
    final lastSyncLabel = state.lastSyncAt == null
        ? 'No cloud sync yet'
        : 'Synced ${DateFormat('MMM d, h:mm a').format(state.lastSyncAt!.toLocal())}';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            BotanicalPalette.pineDeep,
            BotanicalPalette.pinePrimary,
            Color(0xFF1C4E37),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: BotanicalPalette.pinePrimary.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REGISTRAR EXECUTIVE CONSOLE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: BotanicalPalette.champagneGold,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SylvaAcad 057',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: healthColor.withOpacity(0.75),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(healthIcon, size: 14, color: healthColor),
                      const SizedBox(width: 6),
                      Text(
                        healthLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.14)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          state.isSyncing
                              ? 'Synchronizing local queue with Supabase...'
                              : state.syncStatusMessage,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.92),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$syncPercent%',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: BotanicalPalette.champagneGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: state.isSyncing
                        ? const LinearProgressIndicator(
                            minHeight: 7,
                            backgroundColor: Color(0x33FFFFFF),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              BotanicalPalette.champagneGold,
                            ),
                          )
                        : LinearProgressIndicator(
                            minHeight: 7,
                            value: metrics.syncHealthRatio,
                            backgroundColor: const Color(0x33FFFFFF),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              BotanicalPalette.champagneGold,
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 13,
                        color: Colors.white.withOpacity(0.75),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          lastSyncLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white.withOpacity(0.78),
                          ),
                        ),
                      ),
                      if (metrics.unsyncedCount > 0)
                        Text(
                          '${metrics.unsyncedCount} queued',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: BotanicalPalette.champagneGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _RibbonActionPill(
                  icon: Icons.person_add_alt_1_rounded,
                  label: 'Enroll Student',
                  highlighted: true,
                  onTap: onEnrollTap,
                ),
                _RibbonActionPill(
                  icon: state.isSyncing
                      ? Icons.sync_rounded
                      : Icons.cloud_sync_rounded,
                  label: state.isSyncing ? 'Syncing...' : 'Sync Now',
                  onTap: state.isSyncing ? null : onSyncNowTap,
                ),
                _RibbonActionPill(
                  icon: Icons.search_rounded,
                  label: 'Global Search',
                  onTap: onOpenSearchTap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  (String, Color, IconData) _resolveCloudHealth(RegistryConsoleState s) {
    if (!s.cloudConfig.isConfigured) {
      return (
        'Local Only',
        BotanicalPalette.champagneGold,
        Icons.storage_rounded,
      );
    }
    if (!s.isOnline) {
      return (
        'Offline Queue',
        BotanicalPalette.syncPending,
        Icons.wifi_off_rounded,
      );
    }
    if (s.isSyncing) {
      return (
        'Syncing',
        BotanicalPalette.champagneGold,
        Icons.sync_rounded,
      );
    }
    if (s.metrics.failedCount > 0) {
      return (
        'Attention',
        const Color(0xFFF39A9A),
        Icons.warning_amber_rounded,
      );
    }
    if (s.cloudReachable) {
      return (
        'Cloud Healthy',
        const Color(0xFF7BE0A8),
        Icons.cloud_done_rounded,
      );
    }
    return (
      'Ready',
      BotanicalPalette.champagneGold,
      Icons.cloud_queue_rounded,
    );
  }
}

class _RibbonActionPill extends StatelessWidget {
  const _RibbonActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted
          ? BotanicalPalette.champagneGold
          : Colors.white.withOpacity(0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: highlighted ? BotanicalPalette.pineDeep : Colors.white,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color:
                      highlighted ? BotanicalPalette.pineDeep : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
