import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../models/manuscript_entity.dart';
import '../providers/atelier_controllers.dart';
import '../services/atelier_export_dispatcher.dart';
import '../utils/atelier_formatters.dart';
import '../widgets/atelier_modals_057.dart';
import '../widgets/editorial_manuscript_tile.dart';
import 'emerald_scanner_screen.dart';

class EditorialDashboardScreen057 extends StatelessWidget {
  const EditorialDashboardScreen057({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final prefsCtrl = context.watch<AtelierPrefsController>();
    final romanUrdu = prefsCtrl.prefs.preferredLocale.startsWith('Urdu');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEditorialTopHeader(context, romanUrdu),
          const SizedBox(height: 16),
          _buildLargeSearchField(catalog),
          const SizedBox(height: 18),
          _buildStatisticsGrid(context, catalog),
          const SizedBox(height: 20),
          _buildQuickImportStudioBanner(context, catalog),
          const SizedBox(height: 22),
          _buildCategoryStrip(catalog),
          const SizedBox(height: 18),
          _buildReadingActivitySection(context, catalog, prefsCtrl),
          const SizedBox(height: 22),
          if (catalog.recentlyViewed.isNotEmpty) ...[
            _editorialHeading(
              'Recently Viewed Documents',
              badge: '${catalog.recentlyViewed.length} recent',
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 152,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: catalog.recentlyViewed.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) =>
                    _recentEditorialCard(context, catalog.recentlyViewed[idx]),
              ),
            ),
            const SizedBox(height: 22),
          ],
          if (catalog.pinnedFavorites.isNotEmpty) ...[
            _editorialHeading(
              'Favorite Documents',
              badge: '${catalog.pinnedFavorites.length} pinned',
            ),
            const SizedBox(height: 10),
            ...catalog.pinnedFavorites.take(2).map(
                  (ms) => EditorialManuscriptTile057(
                    manuscript: ms,
                    collections: catalog.collections,
                    onOpen: () => AtelierModals057.launchReader(context, ms),
                    onFavorite: () => catalog.toggleFavorite(ms),
                    onEdit: () => AtelierModals057.showEditSheet(context, ms),
                    onDuplicate: () => catalog.duplicate(ms),
                    onPageSnap: () =>
                        AtelierModals057.launchPageSnap(context, ms),
                    onShare: () =>
                        AtelierModals057.shareManuscriptFile(context, ms),
                    onInspect: () =>
                        AtelierModals057.showDetailsSheet(context, ms),
                    onRemove: () => AtelierModals057.confirmRemoval(context, ms),
                  ),
                ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: _editorialHeading(
                  catalog.selectedCategory == 'All'
                      ? 'Curated Manuscripts'
                      : '${catalog.selectedCategory} Manuscripts',
                  badge: '${catalog.visibleManuscripts.length} files',
                ),
              ),
              TextButton(
                onPressed: () => catalog.switchTab(1),
                child: const Text('Browse My Files →'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...catalog.visibleManuscripts.map(
            (ms) => EditorialManuscriptTile057(
              manuscript: ms,
              collections: catalog.collections,
              onOpen: () => AtelierModals057.launchReader(context, ms),
              onFavorite: () => catalog.toggleFavorite(ms),
              onEdit: () => AtelierModals057.showEditSheet(context, ms),
              onDuplicate: () => catalog.duplicate(ms),
              onPageSnap: () => AtelierModals057.launchPageSnap(context, ms),
              onShare: () => AtelierModals057.shareManuscriptFile(context, ms),
              onInspect: () => AtelierModals057.showDetailsSheet(context, ms),
              onRemove: () => AtelierModals057.confirmRemoval(context, ms),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorialTopHeader(BuildContext context, bool romanUrdu) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AtelierPalette057.pureWhiteCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AtelierPalette057.mintBorder),
        boxShadow: [
          BoxShadow(
            color: AtelierPalette057.emeraldPrimary.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/icons/app_icon.png',
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AtelierPalette057.emeraldPrimary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AtelierPalette057.lightMintAccent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'ATELIER EDITION 057',
                    style: TextStyle(
                      color: AtelierPalette057.emeraldPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  romanUrdu
                      ? 'Assalam-o-Alaikum, Samiya!'
                      : 'Good Day, Samiya!',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AtelierPalette057.darkSlateText,
                  ),
                ),
                Text(
                  romanUrdu
                      ? 'PDF Reader 057 • Clean Light Productivity Studio'
                      : 'PDF Reader 057 • Elegant Reading & Document Workspace',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AtelierPalette057.mutedSlateText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLargeSearchField(AtelierCatalogController catalog) {
    return TextField(
      onChanged: catalog.updateSearchTerm,
      decoration: InputDecoration(
        hintText: 'Search manuscripts, categories, or study notes...',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AtelierPalette057.emeraldPrimary,
        ),
        suffixIcon: catalog.searchTerm.isEmpty
            ? null
            : IconButton(
                onPressed: () => catalog.updateSearchTerm(''),
                icon: const Icon(Icons.clear_rounded, size: 18),
              ),
      ),
    );
  }

  Widget _buildStatisticsGrid(
    BuildContext context,
    AtelierCatalogController catalog,
  ) {
    final cols = MediaQuery.of(context).size.width >= 680 ? 4 : 2;
    return GridView.count(
      crossAxisCount: cols,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.15,
      children: [
        _statKpiCard(
          label: 'Documents',
          value: '${catalog.manuscripts.length}',
          icon: Icons.library_books_outlined,
          tint: AtelierPalette057.emeraldPrimary,
        ),
        _statKpiCard(
          label: 'Sheets Read',
          value: '${catalog.totalSheetsRead}',
          icon: Icons.auto_stories_outlined,
          tint: AtelierPalette057.tealSecondary,
        ),
        _statKpiCard(
          label: 'Saved Pins',
          value: '${catalog.pins.length}',
          icon: Icons.push_pin_outlined,
          tint: const Color(0xFF0D9488),
        ),
        _statKpiCard(
          label: 'Storage Used',
          value: AtelierFormatters057.readableSize(catalog.totalVaultBytes),
          icon: Icons.pie_chart_outline_rounded,
          tint: AtelierPalette057.goldStar,
        ),
      ],
    );
  }

  Widget _statKpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color tint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AtelierPalette057.pureWhiteCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AtelierPalette057.slateBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tint.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: tint, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AtelierPalette057.mutedSlateText,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickImportStudioBanner(
    BuildContext context,
    AtelierCatalogController catalog,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AtelierPalette057.emeraldPrimary,
            AtelierPalette057.tealSecondary,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Import & Document Studio',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Import local PDFs, scan paper handouts, or convert pages into high-resolution PNG/JPG assets.',
            style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AtelierPalette057.emeraldPrimary,
                ),
                onPressed: () async {
                  final out = await catalog.importPdfsFromPicker();
                  if (!context.mounted) return;
                  if (out.added.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Added ${out.added.length} manuscript(s).'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.file_open_rounded, size: 17),
                label: const Text('Import PDF'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AtelierPalette057.lightMintAccent,
                  foregroundColor: AtelierPalette057.emeraldPrimary,
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EmeraldScannerScreen057(),
                    ),
                  );
                },
                icon: const Icon(Icons.document_scanner_outlined, size: 17),
                label: const Text('Emerald Scanner'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                onPressed: () => AtelierModals057.launchPageSnap(
                  context,
                  catalog.manuscripts.isNotEmpty
                      ? catalog.manuscripts.first
                      : null,
                ),
                icon: const Icon(Icons.burst_mode_outlined, size: 17),
                label: const Text('PageSnap PNG/JPG'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                onPressed: () async {
                  final csv = AtelierExportDispatcher057.composeCsvLedger(
                    manuscripts: catalog.manuscripts,
                    pins: catalog.pins,
                    sessions: catalog.sessions,
                  );
                  await AtelierExportDispatcher057.shareCsvLedger(csv);
                },
                icon: const Icon(Icons.ios_share_rounded, size: 17),
                label: const Text('Export CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryStrip(AtelierCatalogController catalog) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AtelierPalette057.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, idx) {
          final cat = AtelierPalette057.categories[idx];
          final active = catalog.selectedCategory == cat;
          return ChoiceChip(
            label: Text(cat),
            selected: active,
            selectedColor: AtelierPalette057.emeraldPrimary,
            labelStyle: TextStyle(
              color: active ? Colors.white : AtelierPalette057.darkSlateText,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
            onSelected: (_) => catalog.selectCategory(cat),
          );
        },
      ),
    );
  }

  Widget _buildReadingActivitySection(
    BuildContext context,
    AtelierCatalogController catalog,
    AtelierPrefsController prefsCtrl,
  ) {
    final p = prefsCtrl.prefs;
    final ratio = (p.loggedMinutesToday /
            (p.dailyReadingTargetMin <= 0 ? 40 : p.dailyReadingTargetMin))
        .clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AtelierPalette057.pureWhiteCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AtelierPalette057.slateBorder),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 6,
                  backgroundColor: AtelierPalette057.lightMintAccent,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AtelierPalette057.emeraldPrimary,
                  ),
                ),
                Text(
                  '${(ratio * 100).round()}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reading Activity & Study Goal',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                const SizedBox(height: 3),
                Text(
                  '${p.loggedMinutesToday} of ${p.dailyReadingTargetMin} min today • ${catalog.sessions.length} study sessions logged',
                  style: const TextStyle(
                    color: AtelierPalette057.mutedSlateText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Test Study Reminder Chime',
            onPressed: () async {
              final docTitle = catalog.recentlyViewed.isNotEmpty
                  ? catalog.recentlyViewed.first.displayTitle
                  : null;
              await prefsCtrl.triggerHabitChime(suggestedDoc: docTitle);
            },
            icon: const Icon(
              Icons.notifications_active_outlined,
              color: AtelierPalette057.emeraldPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentEditorialCard(BuildContext context, ManuscriptEntity057 ms) {
    return InkWell(
      onTap: () => AtelierModals057.launchReader(context, ms),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 230,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AtelierPalette057.pureWhiteCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AtelierPalette057.slateBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AtelierPalette057.lightMintAccent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    ms.categoryLabel,
                    style: const TextStyle(
                      color: AtelierPalette057.emeraldPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${ms.completionPercent}%',
                  style: const TextStyle(
                    color: AtelierPalette057.tealSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              ms.displayTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                height: 1.25,
              ),
            ),
            const Spacer(),
            Text(
              'Sheet ${ms.resumeSheet} of ${ms.totalSheets} • ${AtelierFormatters057.friendlyAgo(ms.viewedAt)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AtelierPalette057.mutedSlateText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editorialHeading(String text, {String? badge}) {
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AtelierPalette057.lightMintAccent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                color: AtelierPalette057.emeraldPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
