import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';
import 'console_settings_view.dart';
import 'directory_search_view.dart';
import 'enroll_student_view.dart';
import 'registrar_dashboard_view.dart';
import 'student_directory_view.dart';
import 'sync_monitor_view.dart';

/// Adaptive Botanical Heritage Shell:
/// - NavigationRail on tablets/wide screens (>= 760px)
/// - Bottom NavigationBar + floating Enroll action on mobile phones
class SylvaShellView extends ConsumerWidget {
  const SylvaShellView({super.key});

  static const List<String> _titles = [
    AcademicConstants.appName,
    'Student Directory',
    'Search & Filter',
    'Sync Monitor',
    'Console Settings',
  ];

  static const List<Widget> _pages = [
    RegistrarDashboardView(),
    StudentDirectoryView(),
    DirectorySearchView(),
    SyncMonitorView(),
    ConsoleSettingsView(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(activeShellTabProvider);
    final state = ref.watch(registryControllerProvider);
    final unsyncedCount = state.metrics.unsyncedCount;
    final isWide = MediaQuery.of(context).size.width >= 760;

    void openEnroll() {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const EnrollStudentView()),
      );
    }

    final syncIcon = Badge(
      isLabelVisible: unsyncedCount > 0,
      label: Text('$unsyncedCount'),
      backgroundColor: state.metrics.failedCount > 0
          ? BotanicalPalette.syncFailed
          : BotanicalPalette.champagneGold,
      child: const Icon(Icons.sync_rounded),
    );

    return Scaffold(
      backgroundColor: BotanicalPalette.parchmentBg,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: BotanicalPalette.pinePrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: BotanicalPalette.champagneGold,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _titles[activeIndex],
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (state.isSyncing)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: BotanicalPalette.pinePrimary,
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Sync Now',
              onPressed: () {
                ref
                    .read(registryControllerProvider.notifier)
                    .triggerManualSync();
              },
              icon: const Icon(Icons.cloud_sync_outlined),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: activeIndex,
                  backgroundColor: BotanicalPalette.cardSurface,
                  indicatorColor: BotanicalPalette.sagePanel,
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: FloatingActionButton.small(
                      heroTag: 'rail_enroll_fab',
                      backgroundColor: BotanicalPalette.pinePrimary,
                      foregroundColor: BotanicalPalette.champagneGold,
                      tooltip: 'Enroll Student',
                      onPressed: openEnroll,
                      child: const Icon(Icons.person_add_alt_1_rounded),
                    ),
                  ),
                  onDestinationSelected: (idx) {
                    ref.read(activeShellTabProvider.notifier).state = idx;
                  },
                  destinations: [
                    const NavigationRailDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard_rounded),
                      label: Text('Dashboard'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups_rounded),
                      label: Text('Directory'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.manage_search_rounded),
                      selectedIcon: Icon(Icons.manage_search_rounded),
                      label: Text('Search'),
                    ),
                    NavigationRailDestination(
                      icon: syncIcon,
                      selectedIcon: syncIcon,
                      label: const Text('Sync'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: Text('Settings'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(
                    index: activeIndex,
                    children: _pages,
                  ),
                ),
              ],
            )
          : IndexedStack(
              index: activeIndex,
              children: _pages,
            ),
      floatingActionButton: isWide
          ? null
          : FloatingActionButton.extended(
              key: const Key('fab_enroll_student'),
              backgroundColor: BotanicalPalette.pinePrimary,
              foregroundColor: Colors.white,
              onPressed: openEnroll,
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                color: BotanicalPalette.champagneGold,
              ),
              label: const Text('Enroll'),
            ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: activeIndex,
              backgroundColor: BotanicalPalette.cardSurface,
              indicatorColor: BotanicalPalette.sagePanel,
              onDestinationSelected: (idx) {
                ref.read(activeShellTabProvider.notifier).state = idx;
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Overview',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups_rounded),
                  label: 'Students',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.manage_search_rounded),
                  selectedIcon: Icon(Icons.manage_search_rounded),
                  label: 'Search',
                ),
                NavigationDestination(
                  icon: syncIcon,
                  selectedIcon: syncIcon,
                  label: 'Sync',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }
}
