import 'package:flutter/material.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/student_record.dart';

/// Botanical Heritage status pill indicating a student record's sync state.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final SyncState status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (status) {
      SyncState.synced => (
          BotanicalPalette.syncSynced,
          BotanicalPalette.syncSyncedBg,
          Icons.verified_rounded,
        ),
      SyncState.pending => (
          BotanicalPalette.syncPending,
          BotanicalPalette.syncPendingBg,
          Icons.schedule_rounded,
        ),
      SyncState.syncing => (
          BotanicalPalette.syncSyncing,
          BotanicalPalette.syncSyncingBg,
          Icons.sync_rounded,
        ),
      SyncState.failed => (
          BotanicalPalette.syncFailed,
          BotanicalPalette.syncFailedBg,
          Icons.error_outline_rounded,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}
