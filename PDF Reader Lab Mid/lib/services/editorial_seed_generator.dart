import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum LensFilter057 { natural, emeraldCrisp, monochrome, highContrastInk }

enum LensFrame057 { fullSheet, a4Editorial, memoSlip, badgeCard }

class SeededManuscript057 {
  final String uid;
  final String title;
  final String filename;
  final String collectionKey;
  final String category;
  final String summary;
  final int resumeSheet;
  final bool favorite;
  final bool scanned;
  final Uint8List pdfBytes;
  final int pageTotal;

  const SeededManuscript057({
    required this.uid,
    required this.title,
    required this.filename,
    required this.collectionKey,
    required this.category,
    required this.summary,
    required this.resumeSheet,
    required this.favorite,
    required this.scanned,
    required this.pdfBytes,
    required this.pageTotal,
  });
}

class EditorialSeedGenerator057 {
  EditorialSeedGenerator057._();

  static Future<List<SeededManuscript057>> generateCuratedLibrary() async {
    final docA = await _composeEditorialManuscript(
      heading: 'Human-Centered Mobile UX & Editorial Typography',
      deck: 'Designing Calm, Accessible Reading Interfaces in Material Design 3',
      curator: 'Samiya (FA24-BCS-057)',
      themeColor: PdfColor.fromInt(0xFF047857),
      sections: const [
        (
          'Part I - Visual Hierarchy & Calm Reading Spaces',
          'Editorial reading interfaces prioritize generous margins, balanced line heights, and low-glare soft white surfaces. Readers absorb dense academic papers 27% faster when chrome recedes smoothly during active study.'
        ),
        (
          'Part II - Adaptive Grid Systems Across Form Factors',
          'From compact smartphones to wide iPad and desktop canvases, fluid breakpoints reorganize navigation rails, statistic cards, and multi-column document shelves without cramping touch targets.'
        ),
        (
          'Part III - Provider & ChangeNotifier Reactivity',
          'Scoped ChangeNotifier controllers separate library catalog mutations from visual preferences, keeping frame build times well below 8 milliseconds even during live full-text PDF search.'
        ),
        (
          'Part IV - Non-Destructive Marginalia & Markup',
          'Scholars rely on highlights, underlines, strike-through edits, and margin notes. Saving annotated copies separately preserves archival originals while enabling effortless collaboration.'
        ),
        (
          'Part V - Accessibility & Contrast Ratios',
          'Pairing Deep Slate (#1E293B) body copy with Emerald (#047857) accents achieves WCAG AAA legibility across daylight, warm cream, and evening reading modes.'
        ),
      ],
    );

    final docB = await _composeEditorialManuscript(
      heading: 'Enterprise Relational Persistence & Data Portability',
      deck: 'SQLite Acid Transactions, Bookmark Indexing & Executive Reporting',
      curator: 'Samiya | Systems Architecture',
      themeColor: PdfColor.fromInt(0xFF0F766E),
      sections: const [
        (
          'Part I - Structured Manuscript Catalogs',
          'Relational tables store rich document attributes (titles, collection memberships, completion percentages, and timestamps) ensuring instant library recovery across cold starts.'
        ),
        (
          'Part II - Fine-Grained Sheet Pins & Session Ledgers',
          'Every reading session logs visited sheets and study minutes, powering daily habit rings and one-tap resume directly to the exact paragraph last viewed.'
        ),
        (
          'Part III - Portable CSV & Executive PDF Summaries',
          'Knowledge workers can export their entire reading ledger, bookmarks, and collection metrics to clean CSV spreadsheets, formatted PDF digests, or email summaries.'
        ),
        (
          'Part IV - Stream Verification & Graceful Recovery',
          'Before indexing any imported file, strict PDF parser verification detects truncated or invalid byte streams and guides users with clear, non-technical recovery prompts.'
        ),
      ],
    );

    final docC = await _composeEditorialManuscript(
      heading: 'Product Strategy & Quarterly Research Digest',
      deck: 'Cross-Platform Productivity Workflows for Academic Teams',
      curator: 'Editorial Product Group 057',
      themeColor: PdfColor.fromInt(0xFF0D9488),
      sections: const [
        (
          'Part I - Unified Document Capture & Organization',
          'Combining PDF reading, physical handout scanning, and page-to-image conversion inside one cohesive workspace eliminates context switching between fragmented mobile utilities.'
        ),
        (
          'Part II - Category & Collection Taxonomies',
          'Organizing files across Academic, Business, Design, and Scanned collections keeps hundreds of semester papers structured and searchable within seconds.'
        ),
        (
          'Part III - Habit Loops & Mindful Reminders',
          'Customizable reading targets paired with gentle chime notifications encourage steady daily progress ahead of mid-term and final evaluations.'
        ),
      ],
    );

    final docD = await _composeEditorialManuscript(
      heading: 'Emerald Lens - Scanned Seminar Handout 057',
      deck: 'Digitized Classroom Notes Enhanced with Crisp Contrast Filtering',
      curator: 'CSC303 Lab Mid Capture',
      themeColor: PdfColor.fromInt(0xFF059669),
      sections: const [
        (
          'Sheet 1 - Lecture Whiteboard Summary',
          'Captured seminar handout illustrating Flutter widget lifecycle, state management patterns, and SQLite persistence layers.'
        ),
        (
          'Sheet 2 - Lab Mid Evaluation Checklist',
          'Covers PDF import, multi-page zoom & thumbnails, bookmarks, annotations, document scanner, PDF-to-image PNG/JPG export, and notification sounds.'
        ),
        (
          'Sheet 3 - Submission & Verification Notes',
          'Verified clean architecture, responsive portrait/landscape adaptation, and automated unit tests.'
        ),
      ],
    );

    return [
      SeededManuscript057(
        uid: 'ms_057_ux',
        title: 'Human-Centered Mobile UX & Typography',
        filename: 'Human_Centered_UX_057.pdf',
        collectionKey: 'col_design',
        category: 'Design',
        summary: 'Editorial guide on Material 3 typography, calm reading surfaces, and accessible color contrast.',
        resumeSheet: 4,
        favorite: true,
        scanned: false,
        pdfBytes: docA,
        pageTotal: 5,
      ),
      SeededManuscript057(
        uid: 'ms_057_db',
        title: 'Enterprise Relational Persistence Patterns',
        filename: 'Relational_Persistence_057.pdf',
        collectionKey: 'col_academic',
        category: 'Academic',
        summary: 'SQLite schema patterns for manuscript metadata, sheet pins, and CSV/PDF reporting.',
        resumeSheet: 2,
        favorite: true,
        scanned: false,
        pdfBytes: docB,
        pageTotal: 4,
      ),
      SeededManuscript057(
        uid: 'ms_057_strategy',
        title: 'Product Strategy & Research Digest',
        filename: 'Product_Strategy_Digest_057.pdf',
        collectionKey: 'col_business',
        category: 'Business',
        summary: 'Quarterly productivity workflow research covering collections and reading habit reminders.',
        resumeSheet: 2,
        favorite: false,
        scanned: false,
        pdfBytes: docC,
        pageTotal: 3,
      ),
      SeededManuscript057(
        uid: 'ms_057_scan',
        title: 'Scanned Seminar Handout 057',
        filename: 'Emerald_Seminar_Scan_057.pdf',
        collectionKey: 'col_scans',
        category: 'Scans',
        summary: 'Digitized classroom seminar sheets enhanced with Emerald Lens contrast tuning.',
        resumeSheet: 1,
        favorite: false,
        scanned: true,
        pdfBytes: docD,
        pageTotal: 3,
      ),
    ];
  }

  static Future<Uint8List> _composeEditorialManuscript({
    required String heading,
    required String deck,
    required String curator,
    required PdfColor themeColor,
    required List<(String, String)> sections,
  }) async {
    final doc = pw.Document(title: heading, author: curator);
    final mintTint = PdfColor.fromInt(0xFFECFDF5);

    for (var i = 0; i < sections.length; i++) {
      final sec = sections[i];
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(46),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'ATELIER EDITION 057 | CURATED MANUSCRIPT',
                    style: pw.TextStyle(
                      color: themeColor,
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Sheet ${i + 1} of ${sections.length}',
                    style: pw.TextStyle(
                      color: themeColor,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Container(height: 2.5, color: themeColor),
              pw.SizedBox(height: 20),
              pw.Text(
                heading,
                style: pw.TextStyle(
                  fontSize: 21,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1E293B),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                deck,
                style: const pw.TextStyle(
                  fontSize: 11,
                  color: PdfColor.fromInt(0xFF64748B),
                ),
              ),
              pw.SizedBox(height: 24),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: mintTint,
                  borderRadius: pw.BorderRadius.circular(10),
                  border: pw.Border.all(color: PdfColor.fromInt(0xFFA7F3D0)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      sec.$1,
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                        color: themeColor,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      sec.$2,
                      style: const pw.TextStyle(
                        fontSize: 12,
                        lineSpacing: 5,
                        color: PdfColor.fromInt(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 22),
              pw.Text(
                'Editorial Highlights & Practical Notes',
                style: pw.TextStyle(
                  fontSize: 12.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1E293B),
                ),
              ),
              pw.SizedBox(height: 8),
              _folioPoint(
                themeColor,
                'Searchable vector typography supports instant keyword highlighting across all ${sections.length} sheets.',
              ),
              _folioPoint(
                themeColor,
                'Pin this sheet to Collections or add emerald highlights and margin comments.',
              ),
              _folioPoint(
                themeColor,
                'Convert individual sheets into crisp PNG or JPG assets via PageSnap Studio.',
              ),
              pw.Spacer(),
              pw.Divider(color: PdfColor.fromInt(0xFFE2E8F0)),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Prepared for: $curator',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'PDF Reader 057 | Editorial Productivity Suite',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return doc.save();
  }

  static pw.Widget _folioPoint(PdfColor color, String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 4, right: 8),
            width: 5,
            height: 5,
            decoration: pw.BoxDecoration(
              color: color,
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              text,
              style: const pw.TextStyle(
                fontSize: 10.5,
                color: PdfColor.fromInt(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Generates a clean seminar handout snapshot for testing Emerald Lens scanner without hardware camera
  static Uint8List buildSampleHandoutScan({int sheetNumber = 1}) {
    final sheet = img.Image(width: 720, height: 960);
    img.fill(sheet, color: img.ColorRgb8(250, 253, 251));

    img.drawRect(
      sheet,
      x1: 34,
      y1: 34,
      x2: 686,
      y2: 926,
      color: img.ColorRgb8(4, 120, 87),
      thickness: 4,
    );

    img.fillRect(
      sheet,
      x1: 56,
      y1: 58,
      x2: 664,
      y2: 146,
      color: img.ColorRgb8(209, 250, 229),
    );

    img.drawString(
      sheet,
      'EMERALD LENS 057 - SEMINAR HANDOUT #$sheetNumber',
      font: img.arial24,
      x: 78,
      y: 90,
      color: img.ColorRgb8(4, 120, 87),
    );

    img.drawString(
      sheet,
      'Curator: Samiya (FA24-BCS-057) | CSC303 Lab Mid',
      font: img.arial24,
      x: 72,
      y: 192,
      color: img.ColorRgb8(30, 41, 59),
    );

    for (var i = 0; i < 8; i++) {
      final top = 270 + i * 50;
      img.fillRect(
        sheet,
        x1: 72,
        y1: top,
        x2: (i % 2 == 1) ? 520 : 642,
        y2: top + 14,
        color: img.ColorRgb8(100, 116, 139),
      );
    }

    img.drawRect(
      sheet,
      x1: 72,
      y1: 710,
      x2: 648,
      y2: 870,
      color: img.ColorRgb8(15, 118, 110),
      thickness: 3,
    );
    img.drawString(
      sheet,
      'Emerald Auto-Crop & Contrast Verified',
      font: img.arial24,
      x: 112,
      y: 778,
      color: img.ColorRgb8(4, 120, 87),
    );

    return Uint8List.fromList(img.encodePng(sheet));
  }

  static Uint8List applyLensEnhancement(
    Uint8List sourceBytes, {
    required LensFilter057 filter,
    required LensFrame057 frame,
    int rotationSteps = 0,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) return sourceBytes;

    img.Image canvas = decoded;
    if (rotationSteps % 4 != 0) {
      canvas = img.copyRotate(canvas, angle: (rotationSteps % 4) * 90);
    }

    switch (frame) {
      case LensFrame057.fullSheet:
        break;
      case LensFrame057.a4Editorial:
        final mx = (canvas.width * 0.045).round();
        final my = (canvas.height * 0.04).round();
        canvas = img.copyCrop(
          canvas,
          x: mx,
          y: my,
          width: canvas.width - mx * 2,
          height: canvas.height - my * 2,
        );
        break;
      case LensFrame057.memoSlip:
        final mx = (canvas.width * 0.14).round();
        canvas = img.copyCrop(
          canvas,
          x: mx,
          y: 0,
          width: canvas.width - mx * 2,
          height: canvas.height,
        );
        break;
      case LensFrame057.badgeCard:
        final h = (canvas.height * 0.56).round();
        canvas = img.copyCrop(
          canvas,
          x: (canvas.width * 0.06).round(),
          y: ((canvas.height - h) / 2).round(),
          width: (canvas.width * 0.88).round(),
          height: h,
        );
        break;
    }

    switch (filter) {
      case LensFilter057.natural:
        break;
      case LensFilter057.emeraldCrisp:
        canvas = img.adjustColor(
          canvas,
          contrast: 1.32,
          brightness: 1.05,
          saturation: 1.12,
        );
        break;
      case LensFilter057.monochrome:
        canvas = img.grayscale(canvas);
        canvas = img.adjustColor(canvas, contrast: 1.18);
        break;
      case LensFilter057.highContrastInk:
        canvas = img.grayscale(canvas);
        canvas = img.luminanceThreshold(canvas, threshold: 0.58);
        break;
    }

    return Uint8List.fromList(img.encodePng(canvas));
  }

  static Future<Uint8List> synthesizeScannedManuscript({
    required String title,
    required List<Uint8List> enhancedSheets,
  }) async {
    final doc = pw.Document(title: title, author: 'Emerald Lens 057');
    for (var i = 0; i < enhancedSheets.length; i++) {
      final mem = pw.MemoryImage(enhancedSheets[i]);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(22),
          build: (_) => pw.Column(
            children: [
              pw.Expanded(
                child: pw.Center(child: pw.Image(mem, fit: pw.BoxFit.contain)),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                '$title • Sheet ${i + 1} of ${enhancedSheets.length} (PDF Reader 057)',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ],
          ),
        ),
      );
    }
    return doc.save();
  }
}
