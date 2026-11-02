import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../providers/atelier_controllers.dart';
import 'collections_organizer_screen.dart';
import 'editorial_dashboard_screen.dart';
import 'my_files_shelf_screen.dart';
import 'profile_studio_screen.dart';

class AtelierShellScreen057 extends StatelessWidget {
  const AtelierShellScreen057({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final prefsCtrl = context.watch<AtelierPrefsController>();

    if (catalog.isBusy) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    const tabs = [
      EditorialDashboardScreen057(),
      MyFilesShelfScreen057(),
      CollectionsOrganizerScreen057(),
      ProfileStudioScreen057(),
    ];

    final desktopOrTablet = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (prefsCtrl.activeBanner != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AtelierPalette057.lightMintAccent,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AtelierPalette057.emeraldPrimary),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      color: AtelierPalette057.emeraldPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prefsCtrl.activeBanner!.headline,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: AtelierPalette057.emeraldPrimary,
                            ),
                          ),
                          Text(
                            prefsCtrl.activeBanner!.detail,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AtelierPalette057.darkSlateText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: prefsCtrl.dismissBanner,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Row(
                children: [
                  if (desktopOrTablet)
                    NavigationRail(
                      backgroundColor: AtelierPalette057.pureWhiteCard,
                      indicatorColor: AtelierPalette057.lightMintAccent,
                      selectedIndex: catalog.currentTab,
                      onDestinationSelected: catalog.switchTab,
                      labelType: NavigationRailLabelType.all,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.space_dashboard_outlined),
                          selectedIcon: Icon(
                            Icons.space_dashboard_rounded,
                            color: AtelierPalette057.emeraldPrimary,
                          ),
                          label: Text('Dashboard'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.folder_copy_outlined),
                          selectedIcon: Icon(
                            Icons.folder_copy_rounded,
                            color: AtelierPalette057.emeraldPrimary,
                          ),
                          label: Text('My Files'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.collections_bookmark_outlined),
                          selectedIcon: Icon(
                            Icons.collections_bookmark_rounded,
                            color: AtelierPalette057.emeraldPrimary,
                          ),
                          label: Text('Collections'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(
                            Icons.person_rounded,
                            color: AtelierPalette057.emeraldPrimary,
                          ),
                          label: Text('Profile'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: catalog.currentTab,
                      children: tabs,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: desktopOrTablet
          ? null
          : NavigationBar(
              backgroundColor: AtelierPalette057.pureWhiteCard,
              indicatorColor: AtelierPalette057.lightMintAccent,
              selectedIndex: catalog.currentTab,
              onDestinationSelected: catalog.switchTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.space_dashboard_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.description_outlined),
                  selectedIcon: Icon(
                    Icons.description_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                  label: 'My Files',
                ),
                NavigationDestination(
                  icon: Icon(Icons.collections_bookmark_outlined),
                  selectedIcon: Icon(
                    Icons.collections_bookmark_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                  label: 'Collections',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(
                    Icons.person_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }
}
