import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/botanical_palette.dart';
import '../../data/models/student_record.dart';
import '../../state/registry_providers.dart';
import '../widgets/sync_status_badge.dart';
import 'update_student_view.dart';

/// Screen 6: StudentProfileView
/// Displays a complete academic dossier for a single student with sync metadata,
/// revision version, Edit action, and soft-delete tombstone confirmation.
class StudentProfileView extends ConsumerStatefulWidget {
  const StudentProfileView({
    super.key,
    required this.studentId,
  });

  final String studentId;

  @override
  ConsumerState<StudentProfileView> createState() => _StudentProfileViewState();
}

class _StudentProfileViewState extends ConsumerState<StudentProfileView> {
  StudentRecord? _student;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRecord();
  }

  Future<void> _loadRecord() async {
    final loaded = await ref
        .read(registryControllerProvider.notifier)
        .loadStudentById(widget.studentId);
    if (!mounted) return;
    setState(() {
      _student = loaded;
      _loading = false;
    });
  }

  Future<void> _openEdit(StudentRecord student) async {
    final result = await Navigator.of(context).push<StudentRecord>(
      MaterialPageRoute(
        builder: (_) => UpdateStudentView(student: student),
      ),
    );
    if (result != null && mounted) {
      setState(() => _student = result);
    } else {
      await _loadRecord();
    }
  }

  Future<void> _confirmDelete(StudentRecord student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive & Delete Record?'),
        content: Text(
          'This marks ${student.name} (${student.rollNumber}) as deleted locally using a soft-delete tombstone and synchronizes the removal with Supabase cloud.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('btn_confirm_delete_student'),
            style: FilledButton.styleFrom(
              backgroundColor: BotanicalPalette.syncFailed,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Student'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref
        .read(registryControllerProvider.notifier)
        .deleteStudent(student.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Deleted ${student.name}. Tombstone queued for cloud synchronization.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    // React to state refreshes (e.g. background sync changing status to synced)
    final liveList = ref.watch(registryControllerProvider).students;
    StudentRecord? liveMatch;
    for (final s in liveList) {
      if (s.id == widget.studentId) {
        liveMatch = s;
        break;
      }
    }
    final student = liveMatch ?? _student;
    final theme = Theme.of(context);
    final dateFmt = DateFormat('dd MMM yyyy, hh:mm a');

    return Scaffold(
      backgroundColor: BotanicalPalette.parchmentBg,
      appBar: AppBar(
        title: const Text('Student Academic Dossier'),
        actions: [
          if (student != null && !student.isDeleted) ...[
            IconButton(
              key: const Key('btn_edit_student_appbar'),
              tooltip: 'Edit Student',
              onPressed: () => _openEdit(student),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              key: const Key('btn_delete_student_appbar'),
              tooltip: 'Delete Student',
              onPressed: () => _confirmDelete(student),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: BotanicalPalette.syncFailed,
              ),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: BotanicalPalette.pinePrimary,
                ),
              )
            : student == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.person_off_outlined,
                            size: 48,
                            color: BotanicalPalette.inkSubtle,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Student record not found',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Return to Registry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      // Hero Identity Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              BotanicalPalette.pineDeep,
                              BotanicalPalette.pinePrimary,
                              BotanicalPalette.sageEmerald,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor: BotanicalPalette.champagneGold
                                      .withOpacity(0.22),
                                  child: Text(
                                    student.initials,
                                    style: const TextStyle(
                                      color: BotanicalPalette.champagneGold,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        student.name,
                                        style:
                                            theme.textTheme.titleLarge?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${student.department} • Semester ${student.semester}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: Colors.white.withOpacity(0.84),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _HeroBadge(
                                  icon: Icons.tag_rounded,
                                  label: student.rollNumber,
                                ),
                                _HeroBadge(
                                  icon: Icons.confirmation_number_outlined,
                                  label: student.registrationNumber,
                                ),
                                SyncStatusBadge(status: student.syncStatus),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Contact & Academic Details Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enrollment & Contact Profile',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              _DetailRow(
                                icon: Icons.email_outlined,
                                label: 'Email Address',
                                value: student.email,
                              ),
                              _DetailRow(
                                icon: Icons.phone_outlined,
                                label: 'Phone Number',
                                value: student.phone,
                              ),
                              _DetailRow(
                                icon: Icons.account_balance_outlined,
                                label: 'Department',
                                value: student.department,
                              ),
                              _DetailRow(
                                icon: Icons.layers_outlined,
                                label: 'Current Semester',
                                value: 'Semester ${student.semester}',
                              ),
                              if (student.gender != null &&
                                  student.gender!.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.wc_rounded,
                                  label: 'Gender',
                                  value: student.gender!,
                                ),
                              if (student.address != null &&
                                  student.address!.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Address',
                                  value: student.address!,
                                ),
                              if (student.notes != null &&
                                  student.notes!.isNotEmpty)
                                _DetailRow(
                                  icon: Icons.notes_rounded,
                                  label: 'Academic Notes',
                                  value: student.notes!,
                                  isLast: true,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Synchronization & Audit Metadata Card
                      Card(
                        color: BotanicalPalette.sagePanel,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    size: 19,
                                    color: BotanicalPalette.pinePrimary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Synchronization & Revision Status',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: BotanicalPalette.pinePrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _DetailRow(
                                icon: Icons.fingerprint_rounded,
                                label: 'Record UUID',
                                value: student.id,
                              ),
                              _DetailRow(
                                icon: Icons.history_rounded,
                                label: 'Revision Version',
                                value: 'v${student.version}',
                              ),
                              _DetailRow(
                                icon: Icons.calendar_today_outlined,
                                label: 'Created At',
                                value: dateFmt.format(student.createdAt.toLocal()),
                              ),
                              _DetailRow(
                                icon: Icons.update_rounded,
                                label: 'Last Updated',
                                value: dateFmt.format(student.updatedAt.toLocal()),
                                isLast: student.lastError == null,
                              ),
                              if (student.lastError != null &&
                                  student.lastError!.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: BotanicalPalette.syncFailedBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: BotanicalPalette.syncFailed
                                          .withOpacity(0.35),
                                    ),
                                  ),
                                  child: Text(
                                    'Last Sync Error: ${student.lastError}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: BotanicalPalette.syncFailed,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Primary Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('btn_delete_student_bottom'),
                              onPressed: () => _confirmDelete(student),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: BotanicalPalette.syncFailed,
                                side: BorderSide(
                                  color: BotanicalPalette.syncFailed
                                      .withOpacity(0.45),
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Delete'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              key: const Key('btn_edit_student_bottom'),
                              onPressed: () => _openEdit(student),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit Student'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: BotanicalPalette.champagneGold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: BotanicalPalette.sageEmerald),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodySmall),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: BotanicalPalette.inkDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
