import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../models/manuscript_entity.dart';
import '../providers/atelier_controllers.dart';
import '../services/atelier_export_dispatcher.dart';
import '../services/document_processor_057.dart';
import '../utils/atelier_formatters.dart';

class PageSnapConverterScreen057 extends StatefulWidget {
  final ManuscriptEntity057? preselected;

  const PageSnapConverterScreen057({super.key, this.preselected});

  @override
  State<PageSnapConverterScreen057> createState() =>
      _PageSnapConverterScreen057State();
}

class _PageSnapConverterScreen057State
    extends State<PageSnapConverterScreen057> {
  String? _chosenUid;
  String _format = 'PNG';
  bool _allSheets = true;
  final Set<int> _pickedSheets = {1};
  bool _rendering = false;
  List<PageSnapOutput057> _snaps = [];

  @override
  void initState() {
    super.initState();
    final list = context.read<AtelierCatalogController>().manuscripts;
    _chosenUid =
        widget.preselected?.uid ?? (list.isNotEmpty ? list.first.uid : null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chosenUid != null) _convertNow();
    });
  }

  ManuscriptEntity057? _findCurrent(List<ManuscriptEntity057> all) {
    for (final m in all) {
      if (m.uid == _chosenUid) return m;
    }
    return all.isNotEmpty ? all.first : null;
  }

  Future<void> _convertNow() async {
    final all = context.read<AtelierCatalogController>().manuscripts;
    final target = _findCurrent(all);
    if (target == null || _rendering) return;

    setState(() => _rendering = true);
    try {
      final pdfBytes = await DocumentProcessor057.loadBytes(target);
      final sheets = _allSheets
          ? List<int>.generate(target.totalSheets, (i) => i + 1)
          : (_pickedSheets.toList()..sort());

      final out = await DocumentProcessor057.renderSheetsToImages(
        pdfBytes: pdfBytes,
        sheetNumbers: sheets.isEmpty ? [1] : sheets,
        imageKind: _format,
      );
      if (!mounted) return;
      setState(() => _snaps = out);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PageSnap error: $e')),
      );
    } finally {
      if (mounted) setState(() => _rendering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final active = _findCurrent(catalog.manuscripts);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PageSnap 057 • PDF to PNG / JPG Studio'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AtelierPalette057.pureWhiteCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AtelierPalette057.slateBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: active?.uid,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Choose Manuscript',
                      prefixIcon: Icon(Icons.menu_book_rounded),
                    ),
                    items: catalog.manuscripts
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.uid,
                            child: Text(
                              '${m.displayTitle} (${m.totalSheets} sheets)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (uid) {
                      if (uid == null) return;
                      setState(() {
                        _chosenUid = uid;
                        _pickedSheets
                          ..clear()
                          ..add(1);
                        _snaps = [];
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text(
                        'Export Format:',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('PNG Studio'),
                        selected: _format == 'PNG',
                        onSelected: (_) => setState(() => _format = 'PNG'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('JPG Web'),
                        selected: _format == 'JPG',
                        onSelected: (_) => setState(() => _format = 'JPG'),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Export All Sheets'),
                    subtitle: Text(
                      active == null
                          ? ''
                          : 'Renders all ${active.totalSheets} sheets into $_format files',
                    ),
                    value: _allSheets,
                    activeColor: AtelierPalette057.emeraldPrimary,
                    onChanged: (v) => setState(() => _allSheets = v),
                  ),
                  if (!_allSheets && active != null) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: List.generate(active.totalSheets, (idx) {
                        final n = idx + 1;
                        return FilterChip(
                          label: Text('Sheet $n'),
                          selected: _pickedSheets.contains(n),
                          onSelected: (sel) {
                            setState(() {
                              if (sel) {
                                _pickedSheets.add(n);
                              } else if (_pickedSheets.length > 1) {
                                _pickedSheets.remove(n);
                              }
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _rendering ? null : _convertNow,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        _rendering
                            ? 'Rendering High-DPI Sheets...'
                            : 'Generate $_format Sheet Gallery',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_snaps.isNotEmpty) ...[
              Text(
                'Exported Sheet Gallery (${_snaps.length} $_format Files)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.66,
                ),
                itemCount: _snaps.length,
                itemBuilder: (_, idx) {
                  final s = _snaps[idx];
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AtelierPalette057.pureWhiteCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AtelierPalette057.slateBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                s.imageBytes,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sheet ${s.sheetNumber} • ${s.imageKind}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          '${s.pixelWidth}×${s.pixelHeight} • ${AtelierFormatters057.readableSize(s.imageBytes.length)}',
                          style: const TextStyle(
                            color: AtelierPalette057.mutedSlateText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final ext = s.imageKind.toLowerCase();
                              AtelierExportDispatcher057.shareBytes(
                                data: s.imageBytes,
                                filename: 'sheet_${s.sheetNumber}_057.$ext',
                                mimeType:
                                    ext == 'jpg' ? 'image/jpeg' : 'image/png',
                              );
                            },
                            icon: const Icon(Icons.ios_share_rounded, size: 15),
                            label: const Text(
                              'Share Image',
                              style: TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
