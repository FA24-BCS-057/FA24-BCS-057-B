import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart' as pdfrx;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../utils/local_io_bridge.dart';

class InvalidManuscriptException057 implements Exception {
  final String reason;
  const InvalidManuscriptException057(this.reason);
  @override
  String toString() => reason;
}

class ManuscriptProbe057 {
  final int sheetCount;
  final bool hasSelectableText;
  final String excerpt;

  const ManuscriptProbe057({
    required this.sheetCount,
    required this.hasSelectableText,
    required this.excerpt,
  });
}

class PageSnapOutput057 {
  final int sheetNumber;
  final String imageKind; // 'PNG' or 'JPG'
  final Uint8List imageBytes;
  final int pixelWidth;
  final int pixelHeight;

  const PageSnapOutput057({
    required this.sheetNumber,
    required this.imageKind,
    required this.imageBytes,
    required this.pixelWidth,
    required this.pixelHeight,
  });
}

class DocumentProcessor057 {
  DocumentProcessor057._();

  static Future<Uint8List> loadBytes(ManuscriptEntity057 ms) async {
    if (ms.encodedPayload != null && ms.encodedPayload!.isNotEmpty) {
      try {
        return Uint8List.fromList(base64Decode(ms.encodedPayload!));
      } catch (_) {
        throw const InvalidManuscriptException057(
          'Stored PDF payload is damaged or unreadable.',
        );
      }
    }
    if (!kIsWeb && ms.localUri != null && ms.localUri!.isNotEmpty) {
      final bytes = await loadNativeBytes057(ms.localUri!);
      if (bytes == null) {
        throw const InvalidManuscriptException057(
          'File was moved or deleted from device storage.',
        );
      }
      return bytes;
    }
    throw const InvalidManuscriptException057(
      'Unable to locate PDF source data.',
    );
  }

  static ManuscriptProbe057 probePdf(Uint8List data) {
    if (data.length < 8) {
      throw const InvalidManuscriptException057(
        'File is empty or too short to be a valid PDF.',
      );
    }
    sf.PdfDocument? pdf;
    try {
      pdf = sf.PdfDocument(inputBytes: data);
      final sheets = pdf.pages.count;
      if (sheets <= 0) {
        throw const InvalidManuscriptException057(
          'PDF contains zero pages.',
        );
      }
      final extractor = sf.PdfTextExtractor(pdf);
      final endIdx = sheets > 3 ? 2 : sheets - 1;
      final sample =
          extractor.extractText(startPageIndex: 0, endPageIndex: endIdx).trim();
      return ManuscriptProbe057(
        sheetCount: sheets,
        hasSelectableText: sample.isNotEmpty,
        excerpt: sample.length > 150 ? '${sample.substring(0, 150)}...' : sample,
      );
    } catch (e) {
      if (e is InvalidManuscriptException057) rethrow;
      throw const InvalidManuscriptException057(
        'Corrupted, encrypted, or unsupported PDF binary format.',
      );
    } finally {
      pdf?.dispose();
    }
  }

  static Uint8List bakeMarkupIntoCopy({
    required Uint8List sourcePdf,
    required List<MarkupStroke057> markups,
  }) {
    final doc = sf.PdfDocument(inputBytes: Uint8List.fromList(sourcePdf));
    try {
      for (final m in markups) {
        final idx = m.sheetNumber - 1;
        if (idx < 0 || idx >= doc.pages.count) continue;
        final page = doc.pages[idx];
        final w = page.getClientSize().width;
        final h = page.getClientSize().height;
        final c = Color(m.argbColor);
        final sfCol = sf.PdfColor(c.red, c.green, c.blue);

        switch (m.kind) {
          case MarkupKind057.highlight:
          case MarkupKind057.underline:
          case MarkupKind057.strikethrough:
            final b = m.unitBounds ?? const Rect.fromLTWH(0.1, 0.22, 0.55, 0.04);
            final rect = Rect.fromLTWH(b.left * w, b.top * h, b.width * w, b.height * h);
            final tType = switch (m.kind) {
              MarkupKind057.highlight => sf.PdfTextMarkupAnnotationType.highlight,
              MarkupKind057.underline => sf.PdfTextMarkupAnnotationType.underline,
              _ => sf.PdfTextMarkupAnnotationType.strikethrough,
            };
            page.annotations.add(
              sf.PdfTextMarkupAnnotation(
                rect,
                m.noteBody.isEmpty ? m.kind.name : m.noteBody,
                sfCol,
                author: 'Samiya (057)',
                opacity: m.kind == MarkupKind057.highlight ? 0.40 : 0.9,
                textMarkupAnnotationType: tType,
              ),
            );
            break;

          case MarkupKind057.commentPin:
            final b = m.unitBounds ?? const Rect.fromLTWH(0.8, 0.2, 0.05, 0.05);
            page.annotations.add(
              sf.PdfPopupAnnotation(
                Rect.fromLTWH(b.left * w, b.top * h, 24, 24),
                m.noteBody.isEmpty ? 'Editorial Note' : m.noteBody,
                color: sfCol,
                author: 'PDF Reader 057',
                icon: sf.PdfPopupIcon.note,
              ),
            );
            break;

          case MarkupKind057.inkPen:
            if (m.unitPoints.length >= 2) {
              final pen = sf.PdfPen(sfCol, width: 2.5);
              for (var i = 0; i < m.unitPoints.length - 1; i++) {
                final a = m.unitPoints[i];
                final b = m.unitPoints[i + 1];
                page.graphics.drawLine(
                  pen,
                  Offset(a.dx * w, a.dy * h),
                  Offset(b.dx * w, b.dy * h),
                );
              }
            }
            break;
        }
      }
      return Uint8List.fromList(doc.saveSync());
    } finally {
      doc.dispose();
    }
  }

  static Future<List<PageSnapOutput057>> renderSheetsToImages({
    required Uint8List pdfBytes,
    required List<int> sheetNumbers,
    required String imageKind, // 'PNG' or 'JPG'
    double dpiScale = 1.75,
  }) async {
    final doc = await pdfrx.PdfDocument.openData(Uint8List.fromList(pdfBytes));
    final outputs = <PageSnapOutput057>[];
    try {
      for (final num in sheetNumbers) {
        if (num < 1 || num > doc.pages.length) continue;
        final page = doc.pages[num - 1];
        final pw = (page.width * dpiScale).round();
        final ph = (page.height * dpiScale).round();
        final bmp = await page.render(
          width: pw,
          height: ph,
          fullWidth: pw.toDouble(),
          fullHeight: ph.toDouble(),
          backgroundColor: Colors.white,
        );
        if (bmp == null) continue;
        final uiImage = await bmp.createImage();
        final pngData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
        bmp.dispose();
        uiImage.dispose();
        if (pngData == null) continue;

        Uint8List encoded = pngData.buffer.asUint8List();
        if (imageKind.toUpperCase() == 'JPG') {
          final parsed = img.decodePng(encoded);
          if (parsed != null) {
            encoded = Uint8List.fromList(img.encodeJpg(parsed, quality: 90));
          }
        }
        outputs.add(
          PageSnapOutput057(
            sheetNumber: num,
            imageKind: imageKind.toUpperCase(),
            imageBytes: encoded,
            pixelWidth: pw,
            pixelHeight: ph,
          ),
        );
      }
      return outputs;
    } finally {
      await doc.dispose();
    }
  }
}
