import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../services/atelier_db_engine.dart';
import '../services/document_processor_057.dart';
import '../services/editorial_seed_generator.dart';
import '../utils/local_io_bridge.dart';

class BatchImportOutcome057 {
  final List<ManuscriptEntity057> added;
  final List<String> warnings;

  const BatchImportOutcome057({
    required this.added,
    required this.warnings,
  });
}

class ManuscriptRepository057 {
  final AtelierDbEngine057 _engine;

  const ManuscriptRepository057(this._engine);

  Future<void> prepareCatalog() => _engine.bootstrapIfEmpty();

  Future<List<ManuscriptEntity057>> loadManuscripts() =>
      _engine.queryManuscripts();
  Future<List<CollectionBox057>> loadCollections() =>
      _engine.queryCollections();
  Future<List<SheetPin057>> loadPins() => _engine.queryPins();
  Future<List<ReadingSession057>> loadSessions() => _engine.querySessions();
  Future<StudioPreferences057> loadPrefs() => _engine.loadPreferences();
  Future<void> persistPrefs(StudioPreferences057 p) =>
      _engine.savePreferences(p);

  Future<List<MarkupStroke057>> loadMarkups(String docUid) =>
      _engine.queryMarkups(docUid);
  Future<void> upsertMarkup(MarkupStroke057 m) => _engine.putMarkup(m);
  Future<void> eraseMarkup(String strokeId) => _engine.deleteMarkup(strokeId);

  Future<BatchImportOutcome057> browseAndImportPdfs({
    bool multiSelect = true,
    String collectionKey = 'col_academic',
    String categoryLabel = 'Academic',
  }) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Import PDF Manuscript(s) into PDF Reader 057',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      allowMultiple: multiSelect,
      withData: true,
    );

    if (picked == null || picked.files.isEmpty) {
      return const BatchImportOutcome057(added: [], warnings: []);
    }

    final added = <ManuscriptEntity057>[];
    final warnings = <String>[];

    for (final item in picked.files) {
      try {
        Uint8List? raw = item.bytes;
        if (raw == null && item.path != null) {
          raw = await loadNativeBytes057(item.path!);
        }
        if (raw == null || raw.isEmpty) {
          warnings.add('${item.name}: Could not access file bytes.');
          continue;
        }
        final ms = await indexRawPdfBytes(
          bytes: raw,
          filename: item.name,
          localUri: item.path,
          collectionKey: collectionKey,
          categoryLabel: categoryLabel,
        );
        added.add(ms);
      } on InvalidManuscriptException057 catch (e) {
        warnings.add('${item.name}: ${e.reason}');
      } catch (e) {
        warnings.add('${item.name}: Import error ($e)');
      }
    }

    return BatchImportOutcome057(added: added, warnings: warnings);
  }

  Future<ManuscriptEntity057> indexRawPdfBytes({
    required Uint8List bytes,
    required String filename,
    String? customTitle,
    String? localUri,
    String collectionKey = 'col_academic',
    String categoryLabel = 'Academic',
    String summary = '',
    bool cameraOrigin = false,
  }) async {
    final probe = DocumentProcessor057.probePdf(bytes);
    final now = DateTime.now();
    final neatTitle = (customTitle != null && customTitle.trim().isNotEmpty)
        ? customTitle.trim()
        : filename
            .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
            .replaceAll('_', ' ');

    final entity = ManuscriptEntity057(
      uid: 'ms_${now.microsecondsSinceEpoch}',
      displayTitle: neatTitle,
      rawFilename: filename.endsWith('.pdf') ? filename : '$filename.pdf',
      localUri: localUri,
      encodedPayload: base64Encode(bytes),
      byteLength: bytes.length,
      totalSheets: probe.sheetCount,
      resumeSheet: 1,
      pinnedFavorite: false,
      cameraOrigin: cameraOrigin,
      collectionKey: collectionKey,
      categoryLabel: categoryLabel,
      summaryNote: summary.isNotEmpty ? summary : probe.excerpt,
      addedAt: now,
      editedAt: now,
      viewedAt: now,
    );

    await _engine.putManuscript(entity);
    return entity;
  }

  Future<ManuscriptEntity057> editAttributes({
    required ManuscriptEntity057 ms,
    required String newTitle,
    required String category,
    required String collectionKey,
    required String summary,
  }) async {
    final safeName = newTitle
        .trim()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(' ', '_');
    final updated = ms.copyWith(
      displayTitle: newTitle.trim().isEmpty ? ms.displayTitle : newTitle.trim(),
      rawFilename: '${safeName.isEmpty ? 'Manuscript' : safeName}.pdf',
      categoryLabel: category,
      collectionKey: collectionKey,
      summaryNote: summary.trim(),
      editedAt: DateTime.now(),
    );
    await _engine.putManuscript(updated);
    return updated;
  }

  Future<ManuscriptEntity057> cloneManuscript(ManuscriptEntity057 src) async {
    final now = DateTime.now();
    final copy = src.copyWith(
      uid: 'ms_copy_${now.microsecondsSinceEpoch}',
      displayTitle: '${src.displayTitle} (Edition Copy)',
      rawFilename: src.rawFilename.replaceAll('.pdf', '_copy.pdf'),
      addedAt: now,
      editedAt: now,
      pinnedFavorite: false,
    );
    await _engine.putManuscript(copy);
    return copy;
  }

  Future<ManuscriptEntity057> flipFavorite(ManuscriptEntity057 ms) async {
    final updated = ms.copyWith(
      pinnedFavorite: !ms.pinnedFavorite,
      editedAt: DateTime.now(),
    );
    await _engine.putManuscript(updated);
    return updated;
  }

  Future<ManuscriptEntity057> updateResumeSheet(
    ManuscriptEntity057 ms,
    int sheet,
  ) async {
    final valid = sheet.clamp(1, ms.totalSheets);
    final now = DateTime.now();
    final updated = ms.copyWith(resumeSheet: valid, viewedAt: now);
    await _engine.putManuscript(updated);
    await _engine.logSession(
      ReadingSession057(
        entryId: 'ses_${ms.uid}_${now.millisecondsSinceEpoch}',
        docUid: ms.uid,
        docTitle: ms.displayTitle,
        sheetVisited: valid,
        totalSheets: ms.totalSheets,
        minutesSpent: 5,
        loggedAt: now,
      ),
    );
    return updated;
  }

  Future<void> removeManuscript(String uid) => _engine.removeManuscript(uid);

  Future<SheetPin057> saveSheetPin({
    required ManuscriptEntity057 ms,
    required int sheetNumber,
    required String heading,
    String remark = '',
  }) async {
    final pin = SheetPin057(
      pinId: 'pin_${DateTime.now().microsecondsSinceEpoch}',
      docUid: ms.uid,
      docTitle: ms.displayTitle,
      sheetNumber: sheetNumber,
      heading: heading.trim().isEmpty ? 'Sheet $sheetNumber Pin' : heading.trim(),
      remark: remark.trim(),
      savedAt: DateTime.now(),
    );
    await _engine.putPin(pin);
    return pin;
  }

  Future<void> removePin(String pinId) => _engine.deletePin(pinId);

  Future<CollectionBox057> addCollection({
    required String title,
    required String subtitle,
    required int tintArgb,
  }) async {
    final col = CollectionBox057(
      collectionKey: 'col_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      subtitle: subtitle.trim(),
      tintArgb: tintArgb,
      createdAt: DateTime.now(),
    );
    await _engine.putCollection(col);
    return col;
  }

  Future<ManuscriptEntity057> exportMarkedUpCopy({
    required ManuscriptEntity057 source,
    required List<MarkupStroke057> markups,
  }) async {
    final raw = await DocumentProcessor057.loadBytes(source);
    final baked = DocumentProcessor057.bakeMarkupIntoCopy(
      sourcePdf: raw,
      markups: markups,
    );
    return indexRawPdfBytes(
      bytes: baked,
      filename: source.rawFilename.replaceAll('.pdf', '_marked.pdf'),
      customTitle: '${source.displayTitle} (Annotated)',
      collectionKey: source.collectionKey,
      categoryLabel: source.categoryLabel,
      summary:
          'Editorial annotated copy preserving ${markups.length} markup note(s) from ${source.displayTitle}.',
    );
  }

  Future<ManuscriptEntity057> saveEmeraldScan({
    required String title,
    required List<Uint8List> enhancedSheets,
  }) async {
    final pdfBytes = await EditorialSeedGenerator057.synthesizeScannedManuscript(
      title: title,
      enhancedSheets: enhancedSheets,
    );
    return indexRawPdfBytes(
      bytes: pdfBytes,
      filename: '${title.replaceAll(' ', '_')}.pdf',
      customTitle: title,
      collectionKey: 'col_scans',
      categoryLabel: 'Scans',
      summary:
          'Scanned & enhanced via Emerald Lens 057 (${enhancedSheets.length} sheet(s)).',
      cameraOrigin: true,
    );
  }

  Future<void> clearActivityLedger() => _engine.wipeSessions();
}
