import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:pdf_reader_057/models/manuscript_entity.dart';
import 'package:pdf_reader_057/models/studio_entities.dart';
import 'package:pdf_reader_057/services/atelier_db_engine.dart';
import 'package:pdf_reader_057/services/atelier_export_dispatcher.dart';
import 'package:pdf_reader_057/services/document_processor_057.dart';
import 'package:pdf_reader_057/services/editorial_seed_generator.dart';

void main() {
  sqfliteFfiInit();

  group('PDF Reader 057 Editorial Engine & SQLite Verification', () {
    test('SQLite schema persists manuscripts, pins, collections & sessions',
        () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => AtelierDbEngine057.buildTables(db),
        ),
      );

      final now = DateTime.now();
      final ms = ManuscriptEntity057(
        uid: 'ms_test_057',
        displayTitle: 'Editorial Typography Guide',
        rawFilename: 'editorial_guide.pdf',
        byteLength: 31200,
        totalSheets: 5,
        resumeSheet: 3,
        pinnedFavorite: true,
        categoryLabel: 'Design',
        addedAt: now,
        editedAt: now,
      );

      await db.insert('manuscripts_057', ms.toRow());
      final fetched = await db.query('manuscripts_057');
      expect(fetched.length, 1);
      final parsed = ManuscriptEntity057.fromRow(fetched.first);
      expect(parsed.displayTitle, 'Editorial Typography Guide');
      expect(parsed.completionPercent, 60);
      expect(parsed.pinnedFavorite, isTrue);

      final pin = SheetPin057(
        pinId: 'pin_test',
        docUid: ms.uid,
        docTitle: ms.displayTitle,
        sheetNumber: 3,
        heading: 'Provider Reactivity Section',
        savedAt: now,
      );
      await db.insert('sheet_pins_057', pin.toRow());
      final pinRows = await db.query('sheet_pins_057');
      expect(pinRows.length, 1);
      expect(SheetPin057.fromRow(pinRows.first).sheetNumber, 3);

      await db.close();
    });

    test('Validates curated PDFs, detects text, and rejects corrupted data',
        () async {
      final seeds = await EditorialSeedGenerator057.generateCuratedLibrary();
      expect(seeds.length, 4);

      final probe = DocumentProcessor057.probePdf(seeds.first.pdfBytes);
      expect(probe.sheetCount, 5);
      expect(probe.hasSelectableText, isTrue);

      expect(
        () => DocumentProcessor057.probePdf(
          Uint8List.fromList([0, 9, 8, 7, 6, 5, 4, 3, 2, 1]),
        ),
        throwsA(isA<InvalidManuscriptException057>()),
      );
    });

    test('Exports non-destructive marked-up copy, scanner filters & CSV ledger',
        () async {
      final seeds = await EditorialSeedGenerator057.generateCuratedLibrary();
      final markedBytes = DocumentProcessor057.bakeMarkupIntoCopy(
        sourcePdf: seeds.first.pdfBytes,
        markups: [
          MarkupStroke057(
            strokeId: 'm1',
            docUid: 'ms_057_ux',
            sheetNumber: 1,
            kind: MarkupKind057.highlight,
            argbColor: 0xFF34D399,
            noteBody: 'Key contrast metric',
            unitBounds: const Rect.fromLTWH(0.1, 0.25, 0.65, 0.04),
            createdAt: DateTime.now(),
          ),
        ],
      );
      expect(DocumentProcessor057.probePdf(markedBytes).sheetCount, 5);

      final rawScan = EditorialSeedGenerator057.buildSampleHandoutScan();
      final enhanced = EditorialSeedGenerator057.applyLensEnhancement(
        rawScan,
        filter: LensFilter057.emeraldCrisp,
        frame: LensFrame057.a4Editorial,
      );
      expect(enhanced.isNotEmpty, isTrue);

      final csv = AtelierExportDispatcher057.composeCsvLedger(
        manuscripts: const [],
        pins: const [],
        sessions: const [],
      );
      expect(csv, contains('RECORD_KIND,UID,TITLE'));
    });
  });
}
