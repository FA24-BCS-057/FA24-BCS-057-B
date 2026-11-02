import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../providers/atelier_controllers.dart';
import '../widgets/atelier_modals_057.dart';
import '../widgets/editorial_manuscript_tile.dart';

class MyFilesShelfScreen057 extends StatelessWidget {
  const MyFilesShelfScreen057({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final items = catalog.visibleManuscripts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'My Files & Manuscripts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final out = await catalog.importPdfsFromPicker();
                  if (!context.mounted) return;
                  if (out.added.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Imported ${out.added.length} PDF file(s).'),
                      ),
                    );
                  } else if (out.warnings.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(out.warnings.first)),
                    );
                  }
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Import'),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: catalog.shelfGridMode ? 'List View' : 'Shelf Grid View',
                onPressed: catalog.toggleShelfView,
                icon: Icon(
                  catalog.shelfGridMode
                      ? Icons.format_list_bulleted_rounded
                      : Icons.grid_view_rounded,
                  color: AtelierPalette057.emeraldPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: catalog.updateSearchTerm,
                  decoration: const InputDecoration(
                    hintText: 'Filter My Files by name or note...',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PopupMenuButton<CatalogSortOrder057>(
                tooltip: 'Sort Order',
                onSelected: catalog.changeSort,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: CatalogSortOrder057.recentOpened,
                    child: Text('Sort: Recently Viewed'),
                  ),
                  PopupMenuItem(
                    value: CatalogSortOrder057.titleAsc,
                    child: Text('Sort: Title (A–Z)'),
                  ),
                  PopupMenuItem(
                    value: CatalogSortOrder057.modifiedDate,
                    child: Text('Sort: Date Modified'),
                  ),
                  PopupMenuItem(
                    value: CatalogSortOrder057.sizeBytes,
                    child: Text('Sort: File Size'),
                  ),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: AtelierPalette057.pureWhiteCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AtelierPalette057.slateBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        color: AtelierPalette057.emeraldPrimary,
                        size: 18,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Sort',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AtelierPalette057.categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final c = AtelierPalette057.categories[idx];
                return ChoiceChip(
                  label: Text(c),
                  selected: catalog.selectedCategory == c,
                  onSelected: (_) => catalog.selectCategory(c),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_stories_outlined,
                          size: 52,
                          color: AtelierPalette057.mutedSlateText,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No manuscripts match the current filter.',
                          style: TextStyle(
                            color: AtelierPalette057.mutedSlateText,
                          ),
                        ),
                      ],
                    ),
                  )
                : catalog.shelfGridMode
                    ? GridView.builder(
                        padding: const EdgeInsets.only(bottom: 32),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 260,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.05,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, idx) {
                          final ms = items[idx];
                          return EditorialManuscriptTile057(
                            manuscript: ms,
                            collections: catalog.collections,
                            shelfGrid: true,
                            onOpen: () =>
                                AtelierModals057.launchReader(context, ms),
                            onFavorite: () => catalog.toggleFavorite(ms),
                            onEdit: () =>
                                AtelierModals057.showEditSheet(context, ms),
                            onDuplicate: () => catalog.duplicate(ms),
                            onPageSnap: () =>
                                AtelierModals057.launchPageSnap(context, ms),
                            onShare: () =>
                                AtelierModals057.shareManuscriptFile(context, ms),
                            onInspect: () =>
                                AtelierModals057.showDetailsSheet(context, ms),
                            onRemove: () =>
                                AtelierModals057.confirmRemoval(context, ms),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 32),
                        itemCount: items.length,
                        itemBuilder: (_, idx) {
                          final ms = items[idx];
                          return EditorialManuscriptTile057(
                            manuscript: ms,
                            collections: catalog.collections,
                            shelfGrid: false,
                            onOpen: () =>
                                AtelierModals057.launchReader(context, ms),
                            onFavorite: () => catalog.toggleFavorite(ms),
                            onEdit: () =>
                                AtelierModals057.showEditSheet(context, ms),
                            onDuplicate: () => catalog.duplicate(ms),
                            onPageSnap: () =>
                                AtelierModals057.launchPageSnap(context, ms),
                            onShare: () =>
                                AtelierModals057.shareManuscriptFile(context, ms),
                            onInspect: () =>
                                AtelierModals057.showDetailsSheet(context, ms),
                            onRemove: () =>
                                AtelierModals057.confirmRemoval(context, ms),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
