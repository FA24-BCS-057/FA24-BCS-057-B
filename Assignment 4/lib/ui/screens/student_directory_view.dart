import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/registry_metrics.dart';
import '../../data/models/student_record.dart';
import '../../state/registry_providers.dart';
import '../widgets/sync_status_badge.dart';
import 'enroll_student_view.dart';
import 'student_profile_view.dart';

/// Screen 4: StudentDirectoryView
/// Dual-mode Academic Registry allowing instant switching between:
/// - Registrar Profile Cards
/// - Academic Data Table / Ledger View
/// With live search, department & semester filtering, and sort controls.
class StudentDirectoryView extends ConsumerStatefulWidget {
  const StudentDirectoryView({super.key});

  @override
  ConsumerState<StudentDirectoryView> createState() =>
      _StudentDirectoryViewState();
}

class _StudentDirectoryViewState extends ConsumerState<StudentDirectoryView> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(registryControllerProvider).directoryFilter;
    _searchCtrl = TextEditingController(text: initial.searchQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openDetails(StudentRecord student) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentProfileView(studentId: student.id),
      ),
    );
  }

  void _openEnroll() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const EnrollStudentView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registryControllerProvider);
    final controller = ref.read(registryControllerProvider.notifier);
    final filter = state.directoryFilter;
    final theme = Theme.of(context);

    return Column(
      children: [
        // Top Control Bar: Mode Toggle + Search + Filter Controls
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: BotanicalPalette.cardSurface,
            border: Border(
              bottom: BorderSide(color: BotanicalPalette.warmDivider),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('directory_search_field'),
                      controller: _searchCtrl,
                      onChanged: (value) {
                        controller.setDirectoryFilter(
                          filter.copyWith(searchQuery: value),
                        );
                      },
                      decoration: InputDecoration(
                        hintText: 'Search name, roll no, reg no...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchCtrl.clear();
                                  controller.setDirectoryFilter(
                                    filter.copyWith(searchQuery: ''),
                                  );
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Dual-Mode Switcher (Cards vs Data Table)
                  SegmentedButton<DirectoryPresentationMode>(
                    key: const Key('directory_mode_toggle'),
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? BotanicalPalette.pinePrimary
                            : BotanicalPalette.parchmentBg,
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? Colors.white
                            : BotanicalPalette.pinePrimary,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: DirectoryPresentationMode.cards,
                        icon: Icon(Icons.view_agenda_outlined, size: 18),
                        tooltip: 'Registrar Cards',
                      ),
                      ButtonSegment(
                        value: DirectoryPresentationMode.table,
                        icon: Icon(Icons.table_rows_outlined, size: 18),
                        tooltip: 'Ledger Table',
                      ),
                    ],
                    selected: {state.directoryMode},
                    onSelectionChanged: (selection) {
                      controller.setDirectoryMode(selection.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // Department Filter Dropdown Chip
                    _CompactDropdownChip<String?>(
                      label: filter.department ?? 'All Departments',
                      active: filter.department != null,
                      icon: Icons.account_balance_outlined,
                      items: [
                        const PopupMenuItem<String?>(
                          value: null,
                          child: Text('All Departments'),
                        ),
                        ...AcademicConstants.departments.map(
                          (d) => PopupMenuItem<String?>(
                            value: d,
                            child: Text(d),
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        controller.setDirectoryFilter(
                          value == null
                              ? filter.copyWith(clearDepartment: true)
                              : filter.copyWith(department: value),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    // Semester Filter Dropdown Chip
                    _CompactDropdownChip<int?>(
                      label: filter.semester != null
                          ? 'Sem ${filter.semester}'
                          : 'All Semesters',
                      active: filter.semester != null,
                      icon: Icons.layers_outlined,
                      items: [
                        const PopupMenuItem<int?>(
                          value: null,
                          child: Text('All Semesters'),
                        ),
                        ...AcademicConstants.semesters.map(
                          (s) => PopupMenuItem<int?>(
                            value: s,
                            child: Text('Semester $s'),
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        controller.setDirectoryFilter(
                          value == null
                              ? filter.copyWith(clearSemester: true)
                              : filter.copyWith(semester: value),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    // Sort Dropdown Chip
                    _CompactDropdownChip<StudentSortField>(
                      label: 'Sort: ${filter.sortField.label}',
                      active: filter.sortField != StudentSortField.newest,
                      icon: Icons.sort_rounded,
                      items: StudentSortField.values
                          .map(
                            (field) => PopupMenuItem<StudentSortField>(
                              value: field,
                              child: Text(field.label),
                            ),
                          )
                          .toList(),
                      onSelected: (value) {
                        if (value != null) {
                          controller.setDirectoryFilter(
                            filter.copyWith(sortField: value),
                          );
                        }
                      },
                    ),
                    if (filter.hasActiveFilters) ...[
                      const SizedBox(width: 8),
                      ActionChip(
                        label: const Text('Reset'),
                        avatar: const Icon(Icons.refresh_rounded, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          controller.setDirectoryFilter(
                            const StudentQueryFilter(),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // Count Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${state.students.length} student record${state.students.length == 1 ? '' : 's'}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: BotanicalPalette.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  state.directoryMode == DirectoryPresentationMode.cards
                      ? 'Registrar Card View'
                      : 'Academic Ledger Table',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: BotanicalPalette.sageEmerald,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),

        // Body: Empty State / Cards / Ledger Table
        Expanded(
          child: state.students.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: BotanicalPalette.sagePanel,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.people_outline_rounded,
                            size: 36,
                            color: BotanicalPalette.pinePrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          filter.hasActiveFilters
                              ? 'No matching student records'
                              : 'Academic Directory is Empty',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          filter.hasActiveFilters
                              ? 'Try adjusting your department, semester, or search query.'
                              : 'Enroll students offline or online; all entries sync automatically when connected.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        if (filter.hasActiveFilters)
                          OutlinedButton.icon(
                            onPressed: () {
                              _searchCtrl.clear();
                              controller.setDirectoryFilter(
                                const StudentQueryFilter(),
                              );
                            },
                            icon: const Icon(Icons.filter_alt_off_outlined),
                            label: const Text('Clear Filters'),
                          )
                        else
                          FilledButton.icon(
                            onPressed: _openEnroll,
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text('Enroll Student'),
                          ),
                      ],
                    ),
                  ),
                )
              : state.directoryMode == DirectoryPresentationMode.cards
                  ? ListView.separated(
                      key: const Key('directory_cards_list'),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: state.students.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final student = state.students[index];
                        return _RegistrarStudentCard(
                          student: student,
                          onTap: () => _openDetails(student),
                        );
                      },
                    )
                  : _AcademicLedgerTable(
                      key: const Key('directory_ledger_table'),
                      students: state.students,
                      onSelectStudent: _openDetails,
                    ),
        ),
      ],
    );
  }
}

class _RegistrarStudentCard extends StatelessWidget {
  const _RegistrarStudentCard({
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
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: BotanicalPalette.pinePrimary,
                    child: Text(
                      student.initials,
                      style: const TextStyle(
                        color: BotanicalPalette.champagneGold,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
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
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${student.rollNumber}  •  ${student.registrationNumber}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: BotanicalPalette.sageEmerald,
                            fontWeight: FontWeight.w600,
                          ),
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
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _MiniInfo(
                    icon: Icons.account_balance_outlined,
                    text: student.department,
                  ),
                  _MiniInfo(
                    icon: Icons.layers_outlined,
                    text: 'Semester ${student.semester}',
                  ),
                  _MiniInfo(
                    icon: Icons.phone_outlined,
                    text: student.phone,
                  ),
                  _MiniInfo(
                    icon: Icons.email_outlined,
                    text: student.email,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: BotanicalPalette.inkSubtle),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: BotanicalPalette.inkMuted,
              ),
        ),
      ],
    );
  }
}

class _AcademicLedgerTable extends StatelessWidget {
  const _AcademicLedgerTable({
    super.key,
    required this.students,
    required this.onSelectStudent,
  });

  final List<StudentRecord> students;
  final void Function(StudentRecord) onSelectStudent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              BotanicalPalette.sagePanel,
            ),
            showCheckboxColumn: false,
            columnSpacing: 18,
            columns: [
              DataColumn(
                label: Text(
                  'Student',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Roll No',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Reg No',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Department',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Sem',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Contact',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Sync',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: BotanicalPalette.pinePrimary,
                  ),
                ),
              ),
            ],
            rows: students
                .map(
                  (student) => DataRow(
                    onSelectChanged: (_) => onSelectStudent(student),
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: BotanicalPalette.pinePrimary,
                              child: Text(
                                student.initials,
                                style: const TextStyle(
                                  color: BotanicalPalette.champagneGold,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              student.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(Text(student.rollNumber)),
                      DataCell(Text(student.registrationNumber)),
                      DataCell(Text(student.department)),
                      DataCell(Text('Sem ${student.semester}')),
                      DataCell(Text(student.phone)),
                      DataCell(
                        SyncStatusBadge(
                          status: student.syncStatus,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _CompactDropdownChip<T> extends StatelessWidget {
  const _CompactDropdownChip({
    required this.label,
    required this.active,
    required this.icon,
    required this.items,
    required this.onSelected,
  });

  final String label;
  final bool active;
  final IconData icon;
  final List<PopupMenuEntry<T>> items;
  final void Function(T?) onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: (value) => onSelected(value),
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? BotanicalPalette.pinePrimary
              : BotanicalPalette.parchmentBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? BotanicalPalette.pinePrimary
                : BotanicalPalette.sageBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? BotanicalPalette.champagneGold : BotanicalPalette.pinePrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : BotanicalPalette.inkDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: active ? Colors.white70 : BotanicalPalette.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
