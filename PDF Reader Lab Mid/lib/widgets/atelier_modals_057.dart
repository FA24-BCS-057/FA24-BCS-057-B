import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../models/manuscript_entity.dart';
import '../providers/atelier_controllers.dart';
import '../screens/atelier_reader_view.dart';
import '../screens/pagesnap_converter_screen.dart';
import '../services/atelier_export_dispatcher.dart';
import '../services/document_processor_057.dart';
import '../utils/atelier_formatters.dart';

class AtelierModals057 {
  AtelierModals057._();

  static void launchReader(
    BuildContext context,
    ManuscriptEntity057 ms, {
    int? initialSheet,
    bool expandMarkupRibbon = false,
    String? initialSearchTerm,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AtelierReaderView057(
          manuscript: ms,
          overrideStartSheet: initialSheet,
          startWithMarkupOpen: expandMarkupRibbon,
          initialSearchTerm: initialSearchTerm,
        ),
      ),
    );
  }

  static void launchPageSnap(
    BuildContext context,
    ManuscriptEntity057? initialMs,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PageSnapConverterScreen057(preselected: initialMs),
      ),
    );
  }

  static Future<void> shareManuscriptFile(
    BuildContext context,
    ManuscriptEntity057 ms,
  ) async {
    try {
      final data = await DocumentProcessor057.loadBytes(ms);
      await AtelierExportDispatcher057.shareBytes(
        data: data,
        filename: ms.rawFilename,
        mimeType: 'application/pdf',
        title: 'Shared from PDF Reader 057: ${ms.displayTitle}',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Share error: $e')),
      );
    }
  }

  static Future<void> showEditSheet(
    BuildContext context,
    ManuscriptEntity057 ms,
  ) async {
    final catalog = context.read<AtelierCatalogController>();
    final titleCtrl = TextEditingController(text: ms.displayTitle);
    final summaryCtrl = TextEditingController(text: ms.summaryNote);
    var cat = AtelierPalette057.categories.contains(ms.categoryLabel)
        ? ms.categoryLabel
        : 'Academic';
    var colKey = catalog.collections.any((c) => c.collectionKey == ms.collectionKey)
        ? ms.collectionKey
        : (catalog.collections.isNotEmpty
            ? catalog.collections.first.collectionKey
            : 'col_academic');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Edit Manuscript & Collection'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Manuscript Title',
                    prefixIcon: Icon(Icons.drive_file_rename_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: cat,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: AtelierPalette057.categories
                      .where((c) => c != 'All')
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialog(() => cat = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: colKey,
                  decoration: const InputDecoration(
                    labelText: 'Collection Folder',
                    prefixIcon: Icon(Icons.collections_bookmark_outlined),
                  ),
                  items: catalog.collections
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.collectionKey,
                          child: Text(c.title),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialog(() => colKey = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: summaryCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Editorial Abstract / Summary',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                await catalog.editManuscript(
                  ms: ms,
                  title: titleCtrl.text,
                  category: cat,
                  collectionKey: colKey,
                  summary: summaryCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Manuscript updated.')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> confirmRemoval(
    BuildContext context,
    ManuscriptEntity057 ms,
  ) async {
    final catalog = context.read<AtelierCatalogController>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Manuscript?'),
        content: Text(
          'Permanently delete "${ms.displayTitle}" along with its saved pins and annotations?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep File'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AtelierPalette057.coralDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await catalog.deleteManuscript(ms.uid);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Removed "${ms.displayTitle}".')),
        );
      }
    }
  }

  static void showDetailsSheet(BuildContext context, ManuscriptEntity057 ms) {
    final cols = context.read<AtelierCatalogController>().collections;
    final colName = cols
            .where((c) => c.collectionKey == ms.collectionKey)
            .map((c) => c.title)
            .firstOrNull ??
        ms.categoryLabel;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ms.displayTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              _kv('Filename', ms.rawFilename),
              _kv('Category', ms.categoryLabel),
              _kv('Collection', colName),
              _kv('File Size', AtelierFormatters057.readableSize(ms.byteLength)),
              _kv('Total Sheets', '${ms.totalSheets} pages'),
              _kv(
                'Progress',
                'Sheet ${ms.resumeSheet} of ${ms.totalSheets} (${ms.completionPercent}%)',
              ),
              _kv('Last Modified', AtelierFormatters057.fullTimestamp(ms.editedAt)),
              _kv('Last Viewed', AtelierFormatters057.friendlyAgo(ms.viewedAt)),
              if (ms.summaryNote.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Editorial Summary',
                  style: TextStyle(
                    color: AtelierPalette057.emeraldPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(ms.summaryNote, style: const TextStyle(fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              k,
              style: const TextStyle(
                color: AtelierPalette057.mutedSlateText,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
