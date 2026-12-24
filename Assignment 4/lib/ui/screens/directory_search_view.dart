import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/registry_metrics.dart';
import '../../data/models/student_record.dart';
import '../../state/registry_providers.dart';
import '../widgets/sync_status_badge.dart';
import 'student_profile_view.dart';

/// Screen 8: DirectorySearchView
/// Dedicated multi-facet Search & Filter Console supporting live queries by
/// Student Name, Roll Number, or Registration Number combined with Department,
/// Semester, Sync Status, and Sort filters.
class DirectorySearchView extends ConsumerStatefulWidget {
  const DirectorySearchView({super.key});

  @override
  ConsumerState<DirectorySearchView> createState() =>
      _DirectorySearchViewState();
}

class _DirectorySearchViewState extends ConsumerState<DirectorySearchView> {
  late final TextEditingController _queryCtrl;

  @override
  void initState() {
    super.initState();
    _queryCtrl = TextEditingController(
      text: ref.read(registryControllerProvider).searchFilter.searchQuery,
    );
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registryControllerProvider);
    final controller = ref.read(registryControllerProvider.notifier);
    final filter = state.searchFilter;
    final results = state.searchResults;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Search Input Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Precision Registry Lookup',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Search instantaneously across local SQLite by Full Name, Roll Number, or Registration Number.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('advanced_search_input'),
                  controller: _queryCtrl,
                  onChanged: (value) {
                    controller.setSearchFilter(
                      filter.copyWith(searchQuery: value),
                    );
                  },
                  decoration: InputDecoration(
                    hintText: 'Enter name, roll (e.g. FA24-BCS-057), or reg no...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _queryCtrl.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search text',
                            onPressed: () {
                              _queryCtrl.clear();
                              controller.setSearchFilter(
                                filter.copyWith(searchQuery: ''),
                              );
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 14),

                // Department Filter Chips
                Text(
                  'Department',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: BotanicalPalette.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All'),
                          selected: filter.department == null,
                          onSelected: (_) {
                            controller.setSearchFilter(
                              filter.copyWith(clearDepartment: true),
                            );
                          },
                        ),
                      ),
                      ...AcademicConstants.departments.map(
                        (dept) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(dept),
                            selected: filter.department == dept,
                            onSelected: (selected) {
                              controller.setSearchFilter(
                                selected
                                    ? filter.copyWith(department: dept)
                                    : filter.copyWith(clearDepartment: true),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Semester Filter Chips
                Text(
                  'Semester',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: BotanicalPalette.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: filter.semester == null,
                      onSelected: (_) {
                        controller.setSearchFilter(
                          filter.copyWith(clearSemester: true),
                        );
                      },
                    ),
                    ...AcademicConstants.semesters.map(
                      (sem) => ChoiceChip(
                        label: Text('Sem $sem'),
                        selected: filter.semester == sem,
                        onSelected: (selected) {
                          controller.setSearchFilter(
                            selected
                                ? filter.copyWith(semester: sem)
                                : filter.copyWith(clearSemester: true),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Sync Status Filter & Sort Row
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<SyncState?>(
                        value: filter.syncStatus,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sync Status',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<SyncState?>(
                            value: null,
                            child: Text('Any Status'),
                          ),
                          ...SyncState.values.map(
                            (st) => DropdownMenuItem<SyncState?>(
                              value: st,
                              child: Text(st.label),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          controller.setSearchFilter(
                            value == null
                                ? filter.copyWith(clearSyncStatus: true)
                                : filter.copyWith(syncStatus: value),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<StudentSortField>(
                        value: filter.sortField,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sort Order',
                          isDense: true,
                        ),
                        items: StudentSortField.values
                            .map(
                              (sort) => DropdownMenuItem(
                                value: sort,
                                child: Text(sort.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            controller.setSearchFilter(
                              filter.copyWith(sortField: value),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (filter.hasActiveFilters) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('btn_clear_advanced_filters'),
                      onPressed: () {
                        _queryCtrl.clear();
                        controller.setSearchFilter(const StudentQueryFilter());
                      },
                      icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                      label: const Text('Clear All Filters'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Results Summary Header
        Row(
          children: [
            Text(
              'Matching Records (${results.length})',
              style: theme.textTheme.titleMedium,
            ),
            const Spacer(),
            Text(
              'SQLite Live Query',
              style: theme.textTheme.bodySmall?.copyWith(
                color: BotanicalPalette.sageEmerald,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (results.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.manage_search_rounded,
                    size: 38,
                    color: BotanicalPalette.inkSubtle,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No students match the selected criteria',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Modify your search keyword or broaden the department and semester filters.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          )
        else
          ...results.map(
            (student) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: BotanicalPalette.pinePrimary,
                    child: Text(
                      student.initials,
                      style: const TextStyle(
                        color: BotanicalPalette.champagneGold,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  title: Text(
                    student.name,
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${student.rollNumber} • ${student.registrationNumber}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: BotanicalPalette.sageEmerald,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${student.department} • Semester ${student.semester}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: SyncStatusBadge(
                    status: student.syncStatus,
                    compact: true,
                  ),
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
          ),
      ],
    );
  }
}
