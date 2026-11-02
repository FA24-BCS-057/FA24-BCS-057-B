import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../utils/atelier_formatters.dart';

class HabitChimeAlert057 {
  final String headline;
  final String detail;
  final String chimeUsed;
  final DateTime firedAt;

  const HabitChimeAlert057({
    required this.headline,
    required this.detail,
    required this.chimeUsed,
    required this.firedAt,
  });
}

class AtelierExportDispatcher057 {
  AtelierExportDispatcher057._();

  static String composeCsvLedger({
    required List<ManuscriptEntity057> manuscripts,
    required List<SheetPin057> pins,
    required List<ReadingSession057> sessions,
  }) {
    String q(String v) => '"${v.replaceAll('"', '""')}"';
    final sb = StringBuffer()
      ..writeln('RECORD_KIND,UID,TITLE,CATEGORY_OR_NOTE,PROGRESS,TIMESTAMP');

    for (final m in manuscripts) {
      sb.writeln([
        'MANUSCRIPT',
        q(m.uid),
        q(m.displayTitle),
        q('${m.categoryLabel} | ${AtelierFormatters057.readableSize(m.byteLength)}'),
        q('Sheet ${m.resumeSheet}/${m.totalSheets} (${m.completionPercent}%)'),
        q(m.editedAt.toIso8601String()),
      ].join(','));
    }

    for (final p in pins) {
      sb.writeln([
        'SHEET_PIN',
        q(p.pinId),
        q(p.docTitle),
        q('${p.heading} (${p.remark})'),
        q('Sheet ${p.sheetNumber}'),
        q(p.savedAt.toIso8601String()),
      ].join(','));
    }

    for (final s in sessions) {
      sb.writeln([
        'READING_SESSION',
        q(s.entryId),
        q(s.docTitle),
        q('${s.minutesSpent} min study session'),
        q('Sheet ${s.sheetVisited}/${s.totalSheets}'),
        q(s.loggedAt.toIso8601String()),
      ].join(','));
    }

    return sb.toString();
  }

  static Future<Uint8List> composeExecutiveDigestPdf({
    required List<ManuscriptEntity057> manuscripts,
    required List<SheetPin057> pins,
    required List<ReadingSession057> sessions,
  }) async {
    final doc = pw.Document(
      title: 'PDF Reader 057 - Editorial Reading & Portfolio Digest',
      author: 'Samiya (FA24-BCS-057)',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        build: (_) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF047857),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PDF READER 057 • EXECUTIVE READING PORTFOLIO',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Curated on ${AtelierFormatters057.fullTimestamp(DateTime.now())}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  '${manuscripts.length} Files • ${pins.length} Pins',
                  style: pw.TextStyle(
                    color: PdfColor.fromInt(0xFFD1FAE5),
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            '1. Curated Manuscripts & Reading Progress',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const ['Title', 'Category', 'Sheets', 'Completion', 'Size'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
            ),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFF0F766E)),
            cellStyle: const pw.TextStyle(fontSize: 9),
            data: manuscripts
                .map((m) => [
                      m.displayTitle,
                      m.categoryLabel,
                      '${m.resumeSheet}/${m.totalSheets}',
                      '${m.completionPercent}%',
                      AtelierFormatters057.readableSize(m.byteLength),
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            '2. Pinned Bookmarks & Study Notes',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (pins.isEmpty)
            pw.Text('No sheet pins recorded yet.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Manuscript', 'Sheet', 'Heading', 'Remark'],
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              headerDecoration: PdfColor.fromInt(0xFF047857).letBox(),
              cellStyle: const pw.TextStyle(fontSize: 9),
              data: pins
                  .map((p) => [p.docTitle, 'S.${p.sheetNumber}', p.heading, p.remark])
                  .toList(),
            ),
          pw.SizedBox(height: 18),
          pw.Text(
            '3. Recent Study Activity',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (sessions.isEmpty)
            pw.Text('No study sessions logged.', style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Manuscript', 'Visited Sheet', 'Duration', 'Date'],
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              headerDecoration: PdfColor.fromInt(0xFF0D9488).letBox(),
              cellStyle: const pw.TextStyle(fontSize: 9),
              data: sessions
                  .take(15)
                  .map((s) => [
                        s.docTitle,
                        '${s.sheetVisited}/${s.totalSheets}',
                        '${s.minutesSpent} min',
                        AtelierFormatters057.fullTimestamp(s.loggedAt),
                      ])
                  .toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> shareBytes({
    required Uint8List data,
    required String filename,
    required String mimeType,
    String? title,
  }) async {
    final xf = XFile.fromData(data, name: filename, mimeType: mimeType);
    await SharePlus.instance.share(
      ShareParams(
        files: [xf],
        subject: title ?? filename,
        text: title ?? filename,
      ),
    );
  }

  static Future<void> shareCsvLedger(String csvText) async {
    await shareBytes(
      data: Uint8List.fromList(utf8.encode(csvText)),
      filename: 'pdf_reader_057_ledger.csv',
      mimeType: 'text/csv',
      title: 'PDF Reader 057 Reading Portfolio CSV',
    );
  }

  static Future<bool> composeEmailDigest({
    required List<ManuscriptEntity057> manuscripts,
    required List<SheetPin057> pins,
  }) async {
    final msg = StringBuffer()
      ..writeln('PDF Reader 057 • Reading Portfolio Summary')
      ..writeln('Total Manuscripts: ${manuscripts.length}')
      ..writeln('Pinned Sheets: ${pins.length}')
      ..writeln('');
    for (final m in manuscripts.take(10)) {
      msg.writeln(
        '• ${m.displayTitle} [${m.categoryLabel}] — ${m.completionPercent}% complete',
      );
    }

    final uri = Uri(
      scheme: 'mailto',
      queryParameters: {
        'subject': 'PDF Reader 057 Reading Portfolio Summary',
        'body': msg.toString(),
      },
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri);
    }
    return false;
  }

  static Future<HabitChimeAlert057> fireReadingHabitChime({
    required String chimeName,
    required int doneMin,
    required int targetMin,
    String? suggestedDoc,
  }) async {
    if (!kIsWeb) {
      try {
        await Permission.notification.request();
      } catch (_) {}
    }
    if (chimeName != 'Quiet Focus') {
      try {
        await SystemSound.play(SystemSoundType.alert);
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
    final left = (targetMin - doneMin).clamp(0, 999);
    final body = left == 0
        ? 'Wonderful! You reached your $targetMin min daily reading goal.'
        : '$left minutes remaining for today\'s $targetMin min study goal'
            '${suggestedDoc != null ? ' • Continue "$suggestedDoc"' : '.'}';
    return HabitChimeAlert057(
      headline: 'Atelier Study Chime • $chimeName',
      detail: body,
      chimeUsed: chimeName,
      firedAt: DateTime.now(),
    );
  }
}

extension _PdfColBox on PdfColor {
  pw.BoxDecoration letBox() => pw.BoxDecoration(color: this);
}
