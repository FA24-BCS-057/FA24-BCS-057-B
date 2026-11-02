import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../providers/atelier_controllers.dart';
import '../utils/atelier_formatters.dart';
import '../widgets/atelier_modals_057.dart';

class CollectionsOrganizerScreen057 extends StatefulWidget {
  const CollectionsOrganizerScreen057({super.key});

  @override
  State<CollectionsOrganizerScreen057> createState() =>
      _CollectionsOrganizerScreen057State();
}

class _CollectionsOrganizerScreen057State
    extends State<CollectionsOrganizerScreen057> {
  int _tab = 0; // 0: Collections, 1: Sheet Pins (Bookmarks), 2: Study Ledger

  Future<void> _newCollectionDialog(BuildContext context) async {
    final catalog = context.read<AtelierCatalogController>();
    final titleCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    int tint = AtelierPalette057.emeraldPrimary.value;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Create Editorial Collection'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Collection Name',
                  prefixIcon: Icon(Icons.collections_bookmark_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subCtrl,
                decoration: const InputDecoration(
                  labelText: 'Short Subtitle',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in [
                    0xFF047857,
                    0xFF0F766E,
                    0xFF0D9488,
                    0xFFD97706,
                    0xFFE11D48,
                  ])
                    GestureDetector(
                      onTap: () => setDialog(() => tint = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: tint == c
                                ? AtelierPalette057.darkSlateText
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await catalog.addCollectionBox(
        title: titleCtrl.text,
        subtitle: subCtrl.text.isEmpty ? 'Custom Collection' : subCtrl.text,
        tintArgb: tint,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Collections & Pinned Bookmarks',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _newCollectionDialog(context),
                icon: const Icon(Icons.add_box_outlined, size: 17),
                label: const Text('New Box'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Collections (${catalog.collections.length})'),
                  selected: _tab == 0,
                  onSelected: (_) => setState(() => _tab = 0),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Pinned Sheets (${catalog.pins.length})'),
                  selected: _tab == 1,
                  onSelected: (_) => setState(() => _tab = 1),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Activity Log (${catalog.sessions.length})'),
                  selected: _tab == 2,
                  onSelected: (_) => setState(() => _tab = 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _tab == 0
                ? _buildCollectionsView(context, catalog)
                : _tab == 1
                    ? _buildPinsView(context, catalog)
                    : _buildActivityView(context, catalog),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionsView(
    BuildContext context,
    AtelierCatalogController catalog,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: catalog.collections.length,
      itemBuilder: (_, idx) {
        final col = catalog.collections[idx];
        final docs = catalog.manuscripts
            .where((m) => m.collectionKey == col.collectionKey)
            .toList();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(col.tintArgb).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.collections_bookmark_rounded,
                      color: Color(col.tintArgb),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          col.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        Text(
                          col.subtitle,
                          style: const TextStyle(
                            color: AtelierPalette057.mutedSlateText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AtelierPalette057.lightMintAccent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${docs.length} PDF(s)',
                      style: const TextStyle(
                        color: AtelierPalette057.emeraldPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
              if (docs.isNotEmpty) ...[
                const Divider(height: 20),
                for (final d in docs)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.description_outlined,
                      color: AtelierPalette057.tealSecondary,
                      size: 19,
                    ),
                    title: Text(
                      d.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Text(
                      '${d.completionPercent}%',
                      style: const TextStyle(
                        color: AtelierPalette057.emeraldPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => AtelierModals057.launchReader(context, d),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPinsView(
    BuildContext context,
    AtelierCatalogController catalog,
  ) {
    if (catalog.pins.isEmpty) {
      return const Center(
        child: Text(
          'No pinned bookmarks yet. Tap the pin icon inside any manuscript!',
          textAlign: TextAlign.center,
          style: TextStyle(color: AtelierPalette057.mutedSlateText),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: catalog.pins.length,
      itemBuilder: (_, idx) {
        final pin = catalog.pins[idx];
        final target = catalog.manuscripts
            .where((m) => m.uid == pin.docUid)
            .firstOrNull;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AtelierPalette057.pureWhiteCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AtelierPalette057.slateBorder),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AtelierPalette057.lightMintAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'S.${pin.sheetNumber}',
                style: const TextStyle(
                  color: AtelierPalette057.emeraldPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(
              pin.heading,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${pin.docTitle}${pin.remark.isNotEmpty ? '\n${pin.remark}' : ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              onPressed: () => catalog.removePin(pin.pinId),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AtelierPalette057.coralDanger,
              ),
            ),
            onTap: target == null
                ? null
                : () => AtelierModals057.launchReader(
                      context,
                      target,
                      initialSheet: pin.sheetNumber,
                    ),
          ),
        );
      },
    );
  }

  Widget _buildActivityView(
    BuildContext context,
    AtelierCatalogController catalog,
  ) {
    if (catalog.sessions.isEmpty) {
      return const Center(
        child: Text(
          'No reading sessions recorded yet.',
          style: TextStyle(color: AtelierPalette057.mutedSlateText),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: catalog.sessions.length,
      itemBuilder: (_, idx) {
        final ses = catalog.sessions[idx];
        final target = catalog.manuscripts
            .where((m) => m.uid == ses.docUid)
            .firstOrNull;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AtelierPalette057.pureWhiteCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AtelierPalette057.slateBorder),
          ),
          child: ListTile(
            leading: const Icon(
              Icons.schedule_rounded,
              color: AtelierPalette057.emeraldPrimary,
            ),
            title: Text(
              ses.docTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Sheet ${ses.sheetVisited}/${ses.totalSheets} • ${ses.minutesSpent} min • ${AtelierFormatters057.fullTimestamp(ses.loggedAt)}',
            ),
            onTap: target == null
                ? null
                : () => AtelierModals057.launchReader(
                      context,
                      target,
                      initialSheet: ses.sheetVisited,
                    ),
          ),
        );
      },
    );
  }
}
