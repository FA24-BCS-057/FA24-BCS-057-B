import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../providers/atelier_controllers.dart';
import '../services/atelier_export_dispatcher.dart';
import '../services/document_processor_057.dart';
import '../widgets/sheet_markup_layer.dart';

class AtelierReaderView057 extends StatefulWidget {
  final ManuscriptEntity057 manuscript;
  final int? overrideStartSheet;
  final bool startWithMarkupOpen;
  final String? initialSearchTerm;

  const AtelierReaderView057({
    super.key,
    required this.manuscript,
    this.overrideStartSheet,
    this.startWithMarkupOpen = false,
    this.initialSearchTerm,
  });

  @override
  State<AtelierReaderView057> createState() => _AtelierReaderView057State();
}

class _AtelierReaderView057State extends State<AtelierReaderView057> {
  final PdfViewerController _pdfCtrl = PdfViewerController();
  late final PdfTextSearcher _searcher =
      PdfTextSearcher(_pdfCtrl)..addListener(_refreshUi);
  final TextEditingController _queryCtrl = TextEditingController();

  late ManuscriptEntity057 _ms;
  Uint8List? _rawPdf;
  String? _faultMessage;
  bool _selectableTextAvailable = true;

  int _activeSheet = 1;
  int _sheetCount = 1;
  double _zoomRatio = 1.0;

  bool _distractionFree = false;
  bool _searchBarVisible = false;
  bool _markupRibbonOpen = false;
  bool _horizontalSpread = false;

  String _canvasStyle = 'clean'; // 'clean', 'cream', 'mint', 'night'
  double _comfortDim = 0.0;

  MarkupKind057? _selectedMarkup;
  bool _eraserActive = false;
  int _selectedSwatch = AtelierPalette057.markupSwatches.first;
  List<MarkupStroke057> _markups = [];

  @override
  void initState() {
    super.initState();
    _ms = widget.manuscript;
    _activeSheet = widget.overrideStartSheet ?? widget.manuscript.resumeSheet;
    _sheetCount = max(1, widget.manuscript.totalSheets);
    _markupRibbonOpen = widget.startWithMarkupOpen;
    if (widget.startWithMarkupOpen) {
      _selectedMarkup = MarkupKind057.highlight;
    }

    final prefs = context.read<AtelierPrefsController>().prefs;
    _canvasStyle = prefs.paperCanvasMode;
    _comfortDim = prefs.eyeComfortDim;
    _horizontalSpread = prefs.horizontalSpread;

    _pdfCtrl.addListener(_onZoomOrScroll);
    _openStream();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  void _onZoomOrScroll() {
    if (!mounted || !_pdfCtrl.isReady) return;
    final z = _pdfCtrl.currentZoom;
    if ((z - _zoomRatio).abs() > 0.02) {
      setState(() => _zoomRatio = z);
    }
  }

  Future<void> _openStream() async {
    try {
      final catalog = context.read<AtelierCatalogController>();
      final bytes = await DocumentProcessor057.loadBytes(_ms);
      final probe = DocumentProcessor057.probePdf(bytes);
      final strokes = await catalog.repository.loadMarkups(_ms.uid);

      if (!mounted) return;
      setState(() {
        _rawPdf = bytes;
        _sheetCount = probe.sheetCount;
        _selectableTextAvailable = probe.hasSelectableText;
        _markups = strokes;
      });

      if (widget.initialSearchTerm != null &&
          widget.initialSearchTerm!.trim().isNotEmpty) {
        setState(() => _searchBarVisible = true);
        _queryCtrl.text = widget.initialSearchTerm!;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _faultMessage = e.toString());
    }
  }

  @override
  void dispose() {
    _searcher.removeListener(_refreshUi);
    _searcher.dispose();
    _pdfCtrl.removeListener(_onZoomOrScroll);
    _queryCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  Future<void> _syncVisitedSheet(int sheet) async {
    if (sheet < 1) return;
    setState(() => _activeSheet = sheet);
    _ms = await context
        .read<AtelierCatalogController>()
        .recordSheetVisit(_ms, sheet);
  }

  void _toggleDistractionFree() {
    setState(() => _distractionFree = !_distractionFree);
    SystemChrome.setEnabledSystemUIMode(
      _distractionFree ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  Future<void> _promptJumpSheet() async {
    final c = TextEditingController(text: '$_activeSheet');
    final target = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Go to Sheet'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Sheet number (1 - $_sheetCount)',
            prefixIcon: const Icon(Icons.menu_book_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim())),
            child: const Text('Jump'),
          ),
        ],
      ),
    );
    if (target != null && _pdfCtrl.isReady) {
      final safe = target.clamp(1, _sheetCount);
      await _pdfCtrl.goToPage(pageNumber: safe);
      await _syncVisitedSheet(safe);
    }
  }

  Future<void> _pinCurrentSheet() async {
    final headCtrl =
        TextEditingController(text: 'Sheet $_activeSheet Editorial Pin');
    final remCtrl = TextEditingController();
    final catalog = context.read<AtelierCatalogController>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Pin Sheet $_activeSheet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: headCtrl,
              decoration: const InputDecoration(
                labelText: 'Pin Heading',
                prefixIcon: Icon(Icons.push_pin_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: remCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Study Remark'),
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
            child: const Text('Save Pin'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await catalog.createPin(
        ms: _ms,
        sheetNumber: _activeSheet,
        heading: headCtrl.text,
        remark: remCtrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pinned Sheet $_activeSheet to Collections.')),
        );
      }
    }
  }

  void _showThumbnailsSheet() {
    if (_rawPdf == null) return;
    final copy = Uint8List.fromList(_rawPdf!);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AtelierPalette057.pureWhiteCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.62,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 14, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_mosaic_outlined,
                    color: AtelierPalette057.emeraldPrimary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Sheet Previews ($_sheetCount Sheets)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AtelierPalette057.darkSlateText,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PdfDocumentViewBuilder(
                documentRef: PdfDocumentRefData(
                  copy,
                  sourceName: '${_ms.uid}_sheets',
                ),
                builder: (_, doc) {
                  if (doc == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 150,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.68,
                    ),
                    itemCount: doc.pages.length,
                    itemBuilder: (_, idx) {
                      final num = idx + 1;
                      final current = num == _activeSheet;
                      return GestureDetector(
                        onTap: () async {
                          Navigator.pop(ctx);
                          if (_pdfCtrl.isReady) {
                            await _pdfCtrl.goToPage(pageNumber: num);
                            await _syncVisitedSheet(num);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: current
                                ? AtelierPalette057.lightMintAccent
                                : AtelierPalette057.softWhiteBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: current
                                  ? AtelierPalette057.emeraldPrimary
                                  : AtelierPalette057.slateBorder,
                              width: current ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: PdfPageView(
                                    document: doc,
                                    pageNumber: num,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Sheet $num',
                                style: TextStyle(
                                  color: current
                                      ? AtelierPalette057.emeraldPrimary
                                      : AtelierPalette057.darkSlateText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCanvasPreferencesSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AtelierPalette057.pureWhiteCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Editorial Reading Comfort & Layout',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AtelierPalette057.darkSlateText,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _canvasChip('clean', 'Crisp Daylight', setLocal),
                    _canvasChip('cream', 'Editorial Cream', setLocal),
                    _canvasChip('mint', 'Soft Mint Tint', setLocal),
                    _canvasChip('night', 'Evening Charcoal', setLocal),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.wb_sunny_outlined,
                      color: AtelierPalette057.emeraldPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Screen Brightness Comfort',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Text(
                      '${((1.0 - _comfortDim) * 100).round()}%',
                      style: const TextStyle(
                        color: AtelierPalette057.emeraldPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _comfortDim,
                  min: 0.0,
                  max: 0.55,
                  activeColor: AtelierPalette057.emeraldPrimary,
                  onChanged: (v) {
                    setLocal(() => _comfortDim = v);
                    setState(() => _comfortDim = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Horizontal Book Spread'),
                  subtitle:
                      const Text('Swipe horizontally instead of vertical scroll'),
                  value: _horizontalSpread,
                  activeColor: AtelierPalette057.emeraldPrimary,
                  onChanged: (v) {
                    setLocal(() => _horizontalSpread = v);
                    setState(() => _horizontalSpread = v);
                    if (_pdfCtrl.isReady) _pdfCtrl.relayout();
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          SystemChrome.setPreferredOrientations([
                            DeviceOrientation.portraitUp,
                          ]);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.stay_current_portrait_rounded, size: 16),
                        label: const Text('Portrait'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          SystemChrome.setPreferredOrientations([
                            DeviceOrientation.landscapeLeft,
                            DeviceOrientation.landscapeRight,
                          ]);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.stay_current_landscape_rounded, size: 16),
                        label: const Text('Landscape'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _canvasChip(String mode, String label, StateSetter setLocal) {
    final chosen = _canvasStyle == mode;
    return ChoiceChip(
      label: Text(label),
      selected: chosen,
      selectedColor: AtelierPalette057.lightMintAccent,
      labelStyle: TextStyle(
        color: chosen
            ? AtelierPalette057.emeraldPrimary
            : AtelierPalette057.darkSlateText,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) {
        setLocal(() => _canvasStyle = mode);
        setState(() => _canvasStyle = mode);
      },
    );
  }

  Future<void> _addStroke(MarkupStroke057 draft) async {
    final catalog = context.read<AtelierCatalogController>();
    var note = draft.noteBody;
    if (draft.kind == MarkupKind057.commentPin) {
      final ctrl = TextEditingController();
      final text = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Attach Editorial Margin Note'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Enter margin comment...'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Attach'),
            ),
          ],
        ),
      );
      if (text == null || text.isEmpty) return;
      note = text;
    }

    final saved = MarkupStroke057(
      strokeId: draft.strokeId,
      docUid: _ms.uid,
      sheetNumber: draft.sheetNumber,
      kind: draft.kind,
      argbColor: draft.argbColor,
      noteBody: note,
      unitPoints: draft.unitPoints,
      unitBounds: draft.unitBounds,
      createdAt: draft.createdAt,
    );
    await catalog.repository.upsertMarkup(saved);
    setState(() => _markups = [..._markups, saved]);
  }

  Future<void> _eraseStroke(String strokeId) async {
    await context.read<AtelierCatalogController>().repository.eraseMarkup(strokeId);
    setState(() {
      _markups = _markups.where((m) => m.strokeId != strokeId).toList();
    });
  }

  Future<void> _editCommentPin(MarkupStroke057 pin) async {
    final ctrl = TextEditingController(text: pin.noteBody);
    final repo = context.read<AtelierCatalogController>().repository;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Margin Note • Sheet ${pin.sheetNumber}'),
        content: TextField(controller: ctrl, maxLines: 3),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _eraseStroke(pin.strokeId);
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: AtelierPalette057.coralDanger),
            ),
          ),
          FilledButton(
            onPressed: () async {
              final next = MarkupStroke057(
                strokeId: pin.strokeId,
                docUid: pin.docUid,
                sheetNumber: pin.sheetNumber,
                kind: pin.kind,
                argbColor: pin.argbColor,
                noteBody: ctrl.text.trim(),
                unitPoints: pin.unitPoints,
                unitBounds: pin.unitBounds,
                createdAt: pin.createdAt,
              );
              await repo.upsertMarkup(next);
              setState(() {
                _markups = _markups
                    .map((m) => m.strokeId == next.strokeId ? next : m)
                    .toList();
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportMarkedCopy() async {
    if (_markups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add highlights, notes, or ink before exporting a copy.'),
        ),
      );
      return;
    }
    try {
      final copy =
          await context.read<AtelierCatalogController>().saveAnnotatedCopy(
                source: _ms,
                markups: _markups,
              );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved "${copy.displayTitle}" to My Files! Original PDF untouched.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  Widget _applyCanvasFilter(Widget child) {
    switch (_canvasStyle) {
      case 'cream':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.98, 0.02, 0, 0, 6,
            0.01, 0.95, 0.01, 0, 3,
            0, 0.02, 0.86, 0, -6,
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      case 'mint':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.94, 0, 0, 0, 0,
            0, 0.99, 0, 0, 5,
            0, 0, 0.96, 0, 2,
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      case 'night':
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            -0.88, 0, 0, 0, 240,
            0, -0.88, 0, 0, 244,
            0, 0, -0.86, 0, 242,
            0, 0, 0, 1, 0,
          ]),
          child: child,
        );
      default:
        return child;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stageBg = _canvasStyle == 'night'
        ? const Color(0xFF0F172A)
        : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: stageBg,
      appBar: _distractionFree
          ? null
          : AppBar(
              backgroundColor: AtelierPalette057.pureWhiteCard,
              titleSpacing: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ms.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AtelierPalette057.darkSlateText,
                    ),
                  ),
                  Text(
                    'Sheet $_activeSheet of $_sheetCount • ${(_zoomRatio * 100).round()}% Zoom',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AtelierPalette057.emeraldPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Search Text in Manuscript',
                  onPressed: () {
                    setState(() => _searchBarVisible = !_searchBarVisible);
                    if (!_searchBarVisible) _searcher.resetTextSearch();
                  },
                  icon: Icon(
                    Icons.search_rounded,
                    color: _searchBarVisible
                        ? AtelierPalette057.emeraldPrimary
                        : AtelierPalette057.darkSlateText,
                  ),
                ),
                IconButton(
                  tooltip: 'Editorial Markup Ribbon',
                  onPressed: () {
                    setState(() {
                      _markupRibbonOpen = !_markupRibbonOpen;
                      if (!_markupRibbonOpen) {
                        _selectedMarkup = null;
                        _eraserActive = false;
                      } else {
                        _selectedMarkup ??= MarkupKind057.highlight;
                      }
                    });
                  },
                  icon: Icon(
                    Icons.draw_rounded,
                    color: _markupRibbonOpen
                        ? AtelierPalette057.emeraldPrimary
                        : AtelierPalette057.darkSlateText,
                  ),
                ),
                IconButton(
                  tooltip: 'Pin Current Sheet',
                  onPressed: _pinCurrentSheet,
                  icon: const Icon(Icons.push_pin_outlined),
                ),
                IconButton(
                  tooltip: 'Sheet Previews',
                  onPressed: _showThumbnailsSheet,
                  icon: const Icon(Icons.auto_awesome_mosaic_outlined),
                ),
                IconButton(
                  tooltip: 'Reading Comfort',
                  onPressed: _showCanvasPreferencesSheet,
                  icon: const Icon(Icons.tune_rounded),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'export_markup') {
                      await _exportMarkedCopy();
                    } else if (v == 'share' && _rawPdf != null) {
                      await AtelierExportDispatcher057.shareBytes(
                        data: _rawPdf!,
                        filename: _ms.rawFilename,
                        mimeType: 'application/pdf',
                      );
                    } else if (v == 'focus') {
                      _toggleDistractionFree();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'export_markup',
                      child: Text('Save Annotated Copy'),
                    ),
                    PopupMenuItem(
                      value: 'share',
                      child: Text('Share PDF Manuscript'),
                    ),
                    PopupMenuItem(
                      value: 'focus',
                      child: Text('Distraction-Free Fullscreen'),
                    ),
                  ],
                ),
              ],
            ),
      body: Column(
        children: [
          if (!_distractionFree && _searchBarVisible) _buildMintSearchStrip(),
          if (!_distractionFree && _markupRibbonOpen) _buildMarkupRibbon(),
          Expanded(
            child: Stack(
              children: [
                if (_faultMessage != null)
                  _buildFaultState()
                else if (_rawPdf == null)
                  const Center(child: CircularProgressIndicator())
                else
                  Positioned.fill(
                    child: _applyCanvasFilter(
                      PdfViewer.data(
                        Uint8List.fromList(_rawPdf!),
                        sourceName: _ms.uid,
                        controller: _pdfCtrl,
                        initialPageNumber:
                            _activeSheet.clamp(1, max(1, _sheetCount)),
                        params: PdfViewerParams(
                          margin: 14,
                          backgroundColor: stageBg,
                          maxScale: 6.0,
                          minScale: 0.4,
                          panEnabled: _selectedMarkup == null && !_eraserActive,
                          scaleEnabled:
                              _selectedMarkup == null && !_eraserActive,
                          layoutPages: _horizontalSpread
                              ? (pages, params) {
                                  final maxH = pages.fold<double>(
                                        0.0,
                                        (prev, p) => max(prev, p.height),
                                      ) +
                                      params.margin * 2;
                                  final rects = <Rect>[];
                                  var dx = params.margin;
                                  for (final p in pages) {
                                    rects.add(
                                      Rect.fromLTWH(
                                        dx,
                                        (maxH - p.height) / 2,
                                        p.width,
                                        p.height,
                                      ),
                                    );
                                    dx += p.width + params.margin;
                                  }
                                  return PdfPageLayout(
                                    pageLayouts: rects,
                                    documentSize: Size(dx, maxH),
                                  );
                                }
                              : null,
                          pagePaintCallbacks: [
                            _searcher.pageTextMatchPaintCallback,
                          ],
                          onViewerReady: (doc, ctrl) {
                            if (!mounted) return;
                            setState(() => _sheetCount = doc.pages.length);
                            final z = context
                                .read<AtelierPrefsController>()
                                .prefs
                                .initialZoomFactor;
                            if ((z - 1.0).abs() > 0.05) {
                              ctrl.setZoom(ctrl.centerPosition, z);
                            }
                            if (widget.initialSearchTerm != null &&
                                widget.initialSearchTerm!.trim().isNotEmpty) {
                              _searcher.startTextSearch(
                                widget.initialSearchTerm!.trim(),
                                caseInsensitive: true,
                                goToFirstMatch: true,
                                searchImmediately: true,
                              );
                            }
                          },
                          onPageChanged: (p) {
                            if (p != null) _syncVisitedSheet(p);
                          },
                          pageOverlaysBuilder: (ctx, rect, page) {
                            final local = _markups
                                .where((m) => m.sheetNumber == page.pageNumber)
                                .toList();
                            return [
                              SheetMarkupLayer057(
                                sheetNumber: page.pageNumber,
                                sheetSize: rect.size,
                                strokes: local,
                                selectedKind: _selectedMarkup,
                                eraserMode: _eraserActive,
                                selectedArgb: _selectedSwatch,
                                onAddStroke: _addStroke,
                                onEraseStroke: _eraseStroke,
                                onOpenComment: _editCommentPin,
                              ),
                            ];
                          },
                        ),
                      ),
                    ),
                  ),
                if (_comfortDim > 0.01)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: Colors.black.withOpacity(_comfortDim),
                      ),
                    ),
                  ),
                if (_distractionFree)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: FloatingActionButton.small(
                      backgroundColor: AtelierPalette057.emeraldPrimary,
                      foregroundColor: Colors.white,
                      onPressed: _toggleDistractionFree,
                      child: const Icon(Icons.fullscreen_exit_rounded),
                    ),
                  ),
                if (!_distractionFree && _rawPdf != null && _faultMessage == null)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 14,
                    child: _buildFloatingEmeraldControlPill(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMintSearchStrip() {
    final total = _searcher.matches.length;
    final pos =
        _searcher.currentIndex != null ? _searcher.currentIndex! + 1 : 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: const BoxDecoration(
        color: AtelierPalette057.pureWhiteCard,
        border: Border(bottom: BorderSide(color: AtelierPalette057.slateBorder)),
      ),
      child: Column(
        children: [
          if (!_selectableTextAvailable)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Image-only scanned manuscript: Embedded selectable text was not detected (OCR unavailable).',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 11.5),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _queryCtrl,
                  decoration: InputDecoration(
                    hintText: 'Find phrase inside manuscript...',
                    isDense: true,
                    fillColor: AtelierPalette057.softWhiteBg,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AtelierPalette057.emeraldPrimary,
                      size: 19,
                    ),
                    suffixIcon: _queryCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _queryCtrl.clear();
                              _searcher.resetTextSearch();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 17),
                          ),
                  ),
                  onChanged: (val) {
                    setState(() {});
                    _searcher.startTextSearch(
                      val,
                      caseInsensitive: true,
                      goToFirstMatch: true,
                      searchImmediately: true,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AtelierPalette057.lightMintAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$pos / $total',
                  style: const TextStyle(
                    color: AtelierPalette057.emeraldPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: total > 0 ? () => _searcher.goToPrevMatch() : null,
                icon: const Icon(Icons.expand_less_rounded),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: total > 0 ? () => _searcher.goToNextMatch() : null,
                icon: const Icon(Icons.expand_more_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMarkupRibbon() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AtelierPalette057.lightMintAccent,
        border: Border(bottom: BorderSide(color: AtelierPalette057.mintBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ribbonPill(
              icon: Icons.pan_tool_outlined,
              label: 'Read',
              chosen: _selectedMarkup == null && !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = null;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.border_color_rounded,
              label: 'Highlight',
              chosen:
                  _selectedMarkup == MarkupKind057.highlight && !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = MarkupKind057.highlight;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.format_underlined_rounded,
              label: 'Underline',
              chosen:
                  _selectedMarkup == MarkupKind057.underline && !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = MarkupKind057.underline;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.strikethrough_s_rounded,
              label: 'Strike',
              chosen: _selectedMarkup == MarkupKind057.strikethrough &&
                  !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = MarkupKind057.strikethrough;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.draw_outlined,
              label: 'Ink Pen',
              chosen: _selectedMarkup == MarkupKind057.inkPen && !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = MarkupKind057.inkPen;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.add_comment_outlined,
              label: 'Comment',
              chosen:
                  _selectedMarkup == MarkupKind057.commentPin && !_eraserActive,
              onTap: () => setState(() {
                _selectedMarkup = MarkupKind057.commentPin;
                _eraserActive = false;
              }),
            ),
            _ribbonPill(
              icon: Icons.cleaning_services_outlined,
              label: 'Eraser',
              chosen: _eraserActive,
              onTap: () => setState(() {
                _eraserActive = !_eraserActive;
                if (_eraserActive) _selectedMarkup = null;
              }),
            ),
            const SizedBox(width: 8),
            for (final argb in AtelierPalette057.markupSwatches)
              GestureDetector(
                onTap: () => setState(() => _selectedSwatch = argb),
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: Color(argb),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _selectedSwatch == argb
                          ? AtelierPalette057.darkSlateText
                          : Colors.white,
                      width: 2,
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            FilledButton.icon(
              onPressed: _exportMarkedCopy,
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Save Copy', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ribbonPill({
    required IconData icon,
    required String label,
    required bool chosen,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: chosen
                ? AtelierPalette057.emeraldPrimary
                : AtelierPalette057.pureWhiteCard,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: chosen ? Colors.white : AtelierPalette057.darkSlateText,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color:
                      chosen ? Colors.white : AtelierPalette057.darkSlateText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingEmeraldControlPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AtelierPalette057.pureWhiteCard.withOpacity(0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AtelierPalette057.mintBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _activeSheet > 1 && _pdfCtrl.isReady
                    ? () => _pdfCtrl.goToPage(pageNumber: _activeSheet - 1)
                    : null,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              ),
              Expanded(
                child: Slider(
                  value: _activeSheet.clamp(1, max(1, _sheetCount)).toDouble(),
                  min: 1,
                  max: max(1, _sheetCount).toDouble(),
                  divisions: _sheetCount > 1 ? _sheetCount - 1 : null,
                  activeColor: AtelierPalette057.emeraldPrimary,
                  inactiveColor: AtelierPalette057.lightMintAccent,
                  onChanged: (v) {
                    final s = v.round();
                    setState(() => _activeSheet = s);
                    if (_pdfCtrl.isReady) _pdfCtrl.goToPage(pageNumber: s);
                  },
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _activeSheet < _sheetCount && _pdfCtrl.isReady
                    ? () => _pdfCtrl.goToPage(pageNumber: _activeSheet + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  backgroundColor: AtelierPalette057.lightMintAccent,
                  label: Text(
                    'Sheet $_activeSheet / $_sheetCount',
                    style: const TextStyle(
                      color: AtelierPalette057.emeraldPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: _promptJumpSheet,
                ),
                const SizedBox(width: 6),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Zoom Out',
                  onPressed: _pdfCtrl.isReady ? () => _pdfCtrl.zoomDown() : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Zoom In',
                  onPressed: _pdfCtrl.isReady ? () => _pdfCtrl.zoomUp() : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                TextButton(
                  onPressed: _pdfCtrl.isReady
                      ? () => _pdfCtrl.goTo(
                            _pdfCtrl.calcMatrixFitWidthForPage(
                              pageNumber: _activeSheet,
                            ),
                          )
                      : null,
                  child: const Text('Fit Width', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: _pdfCtrl.isReady
                      ? () => _pdfCtrl.goTo(
                            _pdfCtrl.calcMatrixForFit(pageNumber: _activeSheet),
                          )
                      : null,
                  child: const Text('Fit Sheet', style: TextStyle(fontSize: 12)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Distraction-Free Mode',
                  onPressed: _toggleDistractionFree,
                  icon: const Icon(
                    Icons.open_in_full_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaultState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AtelierPalette057.pureWhiteCard,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
              color: AtelierPalette057.coralDanger,
            ),
            const SizedBox(height: 12),
            const Text(
              'Manuscript Could Not Be Opened',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 8),
            Text(
              _faultMessage ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AtelierPalette057.mutedSlateText),
            ),
          ],
        ),
      ),
    );
  }
}
