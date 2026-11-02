import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../providers/atelier_controllers.dart';
import '../services/editorial_seed_generator.dart';
import '../widgets/atelier_modals_057.dart';

class EmeraldScannerScreen057 extends StatefulWidget {
  const EmeraldScannerScreen057({super.key});

  @override
  State<EmeraldScannerScreen057> createState() =>
      _EmeraldScannerScreen057State();
}

class _EmeraldScannerScreen057State extends State<EmeraldScannerScreen057> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameCtrl = TextEditingController(
    text: 'Emerald Seminar Handout 057',
  );

  final List<Uint8List> _capturedSheets = [];
  int _activeIdx = 0;
  LensFilter057 _filter = LensFilter057.emeraldCrisp;
  LensFrame057 _frame = LensFrame057.a4Editorial;
  int _rotations = 0;
  bool _compiling = false;

  @override
  void initState() {
    super.initState();
    _capturedSheets.add(
      EditorialSeedGenerator057.buildSampleHandoutScan(sheetNumber: 1),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _grabImage(ImageSource src) async {
    if (!kIsWeb && src == ImageSource.camera) {
      try {
        await Permission.camera.request();
      } catch (_) {}
    }
    try {
      final xf = await _picker.pickImage(source: src, imageQuality: 92);
      if (xf == null) return;
      final data = await xf.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedSheets.add(data);
        _activeIdx = _capturedSheets.length - 1;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _capturedSheets.add(
          EditorialSeedGenerator057.buildSampleHandoutScan(
            sheetNumber: _capturedSheets.length + 1,
          ),
        );
        _activeIdx = _capturedSheets.length - 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Camera unavailable — added sample seminar sheet.'),
        ),
      );
    }
  }

  Uint8List _previewSheet() {
    if (_capturedSheets.isEmpty) return Uint8List(0);
    final raw =
        _capturedSheets[_activeIdx.clamp(0, _capturedSheets.length - 1)];
    return EditorialSeedGenerator057.applyLensEnhancement(
      raw,
      filter: _filter,
      frame: _frame,
      rotationSteps: _rotations,
    );
  }

  Future<void> _saveToCatalog() async {
    if (_capturedSheets.isEmpty || _compiling) return;
    setState(() => _compiling = true);
    try {
      final processed = _capturedSheets
          .map(
            (b) => EditorialSeedGenerator057.applyLensEnhancement(
              b,
              filter: _filter,
              frame: _frame,
              rotationSteps: _rotations,
            ),
          )
          .toList();

      final saved = await context
          .read<AtelierCatalogController>()
          .saveScannedManuscript(
            title: _nameCtrl.text.trim().isEmpty
                ? 'Emerald Scan'
                : _nameCtrl.text.trim(),
            sheets: processed,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved "${saved.displayTitle}" (${processed.length} sheets) to My Files!',
          ),
        ),
      );
      Navigator.pop(context);
      AtelierModals057.launchReader(context, saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scanner error: $e')),
      );
    } finally {
      if (mounted) setState(() => _compiling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rendered = _previewSheet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emerald Lens 057 • Document Scanner'),
        actions: [
          IconButton(
            tooltip: 'Rotate Sheet 90°',
            onPressed: () => setState(() => _rotations = (_rotations + 1) % 4),
            icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Scanned Manuscript Title',
                prefixIcon: Icon(Icons.document_scanner_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () => _grabImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Capture Camera'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _grabImage(ImageSource.gallery),
                  icon: const Icon(Icons.image_search_rounded, size: 18),
                  label: const Text('Pick Gallery'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _capturedSheets.add(
                        EditorialSeedGenerator057.buildSampleHandoutScan(
                          sheetNumber: _capturedSheets.length + 1,
                        ),
                      );
                      _activeIdx = _capturedSheets.length - 1;
                    });
                  },
                  icon: const Icon(Icons.post_add_rounded, size: 18),
                  label: const Text('Add Seminar Sheet'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 310,
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AtelierPalette057.pureWhiteCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AtelierPalette057.mintBorder),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(rendered, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sheet ${_activeIdx + 1} of ${_capturedSheets.length} • ${_filter.name.toUpperCase()}',
                    style: const TextStyle(
                      color: AtelierPalette057.emeraldPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (_capturedSheets.length > 1) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _capturedSheets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) => ChoiceChip(
                    label: Text('Sheet ${idx + 1}'),
                    selected: idx == _activeIdx,
                    onSelected: (_) => setState(() => _activeIdx = idx),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Document Crop Geometry',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _frameChip(LensFrame057.fullSheet, 'Full Capture'),
                _frameChip(LensFrame057.a4Editorial, 'A4 Editorial Trim'),
                _frameChip(LensFrame057.memoSlip, 'Memo Strip'),
                _frameChip(LensFrame057.badgeCard, 'ID / Index Card'),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Tone & Contrast Enhancement',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _filterChip(LensFilter057.natural, 'Natural'),
                _filterChip(LensFilter057.emeraldCrisp, 'Emerald Crisp'),
                _filterChip(LensFilter057.monochrome, 'Monochrome'),
                _filterChip(LensFilter057.highContrastInk, 'High-Contrast Ink'),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _compiling ? null : _saveToCatalog,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(
                  _compiling
                      ? 'Building Multi-Sheet PDF...'
                      : 'Create PDF from ${_capturedSheets.length} Sheet(s)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frameChip(LensFrame057 f, String text) => ChoiceChip(
        label: Text(text),
        selected: _frame == f,
        onSelected: (_) => setState(() => _frame = f),
      );

  Widget _filterChip(LensFilter057 flt, String text) => ChoiceChip(
        label: Text(text),
        selected: _filter == flt,
        onSelected: (_) => setState(() => _filter = flt),
      );
}
