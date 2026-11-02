import 'dart:convert';
import 'package:flutter/material.dart';

class SheetPin057 {
  final String pinId;
  final String docUid;
  final String docTitle;
  final int sheetNumber;
  final String heading;
  final String remark;
  final DateTime savedAt;

  const SheetPin057({
    required this.pinId,
    required this.docUid,
    required this.docTitle,
    required this.sheetNumber,
    required this.heading,
    this.remark = '',
    required this.savedAt,
  });

  Map<String, dynamic> toRow() => {
        'pin_id': pinId,
        'doc_uid': docUid,
        'doc_title': docTitle,
        'sheet_number': sheetNumber,
        'heading': heading,
        'remark': remark,
        'saved_iso': savedAt.toIso8601String(),
      };

  factory SheetPin057.fromRow(Map<String, dynamic> r) => SheetPin057(
        pinId: r['pin_id'] as String,
        docUid: r['doc_uid'] as String,
        docTitle: (r['doc_title'] as String?) ?? 'Document',
        sheetNumber: (r['sheet_number'] as num).toInt(),
        heading: r['heading'] as String,
        remark: (r['remark'] as String?) ?? '',
        savedAt:
            DateTime.tryParse(r['saved_iso'] as String? ?? '') ?? DateTime.now(),
      );
}

enum MarkupKind057 { highlight, underline, strikethrough, inkPen, commentPin }

class MarkupStroke057 {
  final String strokeId;
  final String docUid;
  final int sheetNumber;
  final MarkupKind057 kind;
  final int argbColor;
  final String noteBody;
  final List<Offset> unitPoints;
  final Rect? unitBounds;
  final DateTime createdAt;

  const MarkupStroke057({
    required this.strokeId,
    required this.docUid,
    required this.sheetNumber,
    required this.kind,
    required this.argbColor,
    this.noteBody = '',
    this.unitPoints = const [],
    this.unitBounds,
    required this.createdAt,
  });

  Map<String, dynamic> toRow() => {
        'stroke_id': strokeId,
        'doc_uid': docUid,
        'sheet_number': sheetNumber,
        'kind': kind.name,
        'argb_color': argbColor,
        'note_body': noteBody,
        'pts_encoded': jsonEncode(
          unitPoints.map((e) => {'u': e.dx, 'v': e.dy}).toList(),
        ),
        'box_encoded': unitBounds == null
            ? null
            : jsonEncode({
                'x': unitBounds!.left,
                'y': unitBounds!.top,
                'w': unitBounds!.width,
                'h': unitBounds!.height,
              }),
        'created_iso': createdAt.toIso8601String(),
      };

  factory MarkupStroke057.fromRow(Map<String, dynamic> r) {
    final pts = <Offset>[];
    final rawPts = r['pts_encoded'] as String?;
    if (rawPts != null && rawPts.isNotEmpty) {
      for (final item in (jsonDecode(rawPts) as List<dynamic>)) {
        final m = item as Map<String, dynamic>;
        pts.add(Offset((m['u'] as num).toDouble(), (m['v'] as num).toDouble()));
      }
    }
    Rect? box;
    final rawBox = r['box_encoded'] as String?;
    if (rawBox != null && rawBox.isNotEmpty) {
      final b = jsonDecode(rawBox) as Map<String, dynamic>;
      box = Rect.fromLTWH(
        (b['x'] as num).toDouble(),
        (b['y'] as num).toDouble(),
        (b['w'] as num).toDouble(),
        (b['h'] as num).toDouble(),
      );
    }
    final kName = r['kind'] as String? ?? 'highlight';
    final kind = MarkupKind057.values.firstWhere(
      (e) => e.name == kName,
      orElse: () => MarkupKind057.highlight,
    );
    return MarkupStroke057(
      strokeId: r['stroke_id'] as String,
      docUid: r['doc_uid'] as String,
      sheetNumber: (r['sheet_number'] as num).toInt(),
      kind: kind,
      argbColor: (r['argb_color'] as num).toInt(),
      noteBody: (r['note_body'] as String?) ?? '',
      unitPoints: pts,
      unitBounds: box,
      createdAt:
          DateTime.tryParse(r['created_iso'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class CollectionBox057 {
  final String collectionKey;
  final String title;
  final String subtitle;
  final int tintArgb;
  final DateTime createdAt;

  const CollectionBox057({
    required this.collectionKey,
    required this.title,
    required this.subtitle,
    required this.tintArgb,
    required this.createdAt,
  });

  Map<String, dynamic> toRow() => {
        'collection_key': collectionKey,
        'title': title,
        'subtitle': subtitle,
        'tint_argb': tintArgb,
        'created_iso': createdAt.toIso8601String(),
      };

  factory CollectionBox057.fromRow(Map<String, dynamic> r) => CollectionBox057(
        collectionKey: r['collection_key'] as String,
        title: r['title'] as String,
        subtitle: (r['subtitle'] as String?) ?? '',
        tintArgb: (r['tint_argb'] as num).toInt(),
        createdAt: DateTime.tryParse(r['created_iso'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ReadingSession057 {
  final String entryId;
  final String docUid;
  final String docTitle;
  final int sheetVisited;
  final int totalSheets;
  final int minutesSpent;
  final DateTime loggedAt;

  const ReadingSession057({
    required this.entryId,
    required this.docUid,
    required this.docTitle,
    required this.sheetVisited,
    required this.totalSheets,
    this.minutesSpent = 6,
    required this.loggedAt,
  });

  Map<String, dynamic> toRow() => {
        'entry_id': entryId,
        'doc_uid': docUid,
        'doc_title': docTitle,
        'sheet_visited': sheetVisited,
        'total_sheets': totalSheets,
        'minutes_spent': minutesSpent,
        'logged_iso': loggedAt.toIso8601String(),
      };

  factory ReadingSession057.fromRow(Map<String, dynamic> r) => ReadingSession057(
        entryId: r['entry_id'] as String,
        docUid: r['doc_uid'] as String,
        docTitle: r['doc_title'] as String,
        sheetVisited: (r['sheet_visited'] as num).toInt(),
        totalSheets: (r['total_sheets'] as num).toInt(),
        minutesSpent: (r['minutes_spent'] as num?)?.toInt() ?? 5,
        loggedAt:
            DateTime.tryParse(r['logged_iso'] as String? ?? '') ?? DateTime.now(),
      );
}

class StudioPreferences057 {
  final bool useEveningTheme;
  final String paperCanvasMode; // 'clean', 'cream', 'mint', 'night'
  final double initialZoomFactor;
  final bool horizontalSpread;
  final String orientationMode; // 'auto', 'portrait', 'landscape'
  final double eyeComfortDim;
  final String preferredLocale; // 'English', 'Urdu (Roman)'
  final String chimeSound;
  final bool habitRemindersOn;
  final int dailyReadingTargetMin;
  final int loggedMinutesToday;

  const StudioPreferences057({
    this.useEveningTheme = false,
    this.paperCanvasMode = 'clean',
    this.initialZoomFactor = 1.0,
    this.horizontalSpread = false,
    this.orientationMode = 'auto',
    this.eyeComfortDim = 0.0,
    this.preferredLocale = 'English',
    this.chimeSound = 'Emerald Bell',
    this.habitRemindersOn = true,
    this.dailyReadingTargetMin = 40,
    this.loggedMinutesToday = 28,
  });

  StudioPreferences057 copyWith({
    bool? useEveningTheme,
    String? paperCanvasMode,
    double? initialZoomFactor,
    bool? horizontalSpread,
    String? orientationMode,
    double? eyeComfortDim,
    String? preferredLocale,
    String? chimeSound,
    bool? habitRemindersOn,
    int? dailyReadingTargetMin,
    int? loggedMinutesToday,
  }) {
    return StudioPreferences057(
      useEveningTheme: useEveningTheme ?? this.useEveningTheme,
      paperCanvasMode: paperCanvasMode ?? this.paperCanvasMode,
      initialZoomFactor: initialZoomFactor ?? this.initialZoomFactor,
      horizontalSpread: horizontalSpread ?? this.horizontalSpread,
      orientationMode: orientationMode ?? this.orientationMode,
      eyeComfortDim: eyeComfortDim ?? this.eyeComfortDim,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      chimeSound: chimeSound ?? this.chimeSound,
      habitRemindersOn: habitRemindersOn ?? this.habitRemindersOn,
      dailyReadingTargetMin:
          dailyReadingTargetMin ?? this.dailyReadingTargetMin,
      loggedMinutesToday: loggedMinutesToday ?? this.loggedMinutesToday,
    );
  }

  Map<String, String> toMap() => {
        'useEveningTheme': useEveningTheme.toString(),
        'paperCanvasMode': paperCanvasMode,
        'initialZoomFactor': initialZoomFactor.toString(),
        'horizontalSpread': horizontalSpread.toString(),
        'orientationMode': orientationMode,
        'eyeComfortDim': eyeComfortDim.toString(),
        'preferredLocale': preferredLocale,
        'chimeSound': chimeSound,
        'habitRemindersOn': habitRemindersOn.toString(),
        'dailyReadingTargetMin': dailyReadingTargetMin.toString(),
        'loggedMinutesToday': loggedMinutesToday.toString(),
      };

  factory StudioPreferences057.fromMap(Map<String, String> m) {
    return StudioPreferences057(
      useEveningTheme: (m['useEveningTheme'] ?? 'false') == 'true',
      paperCanvasMode: m['paperCanvasMode'] ?? 'clean',
      initialZoomFactor:
          double.tryParse(m['initialZoomFactor'] ?? '1.0') ?? 1.0,
      horizontalSpread: (m['horizontalSpread'] ?? 'false') == 'true',
      orientationMode: m['orientationMode'] ?? 'auto',
      eyeComfortDim: double.tryParse(m['eyeComfortDim'] ?? '0.0') ?? 0.0,
      preferredLocale: m['preferredLocale'] ?? 'English',
      chimeSound: m['chimeSound'] ?? 'Emerald Bell',
      habitRemindersOn: (m['habitRemindersOn'] ?? 'true') == 'true',
      dailyReadingTargetMin:
          int.tryParse(m['dailyReadingTargetMin'] ?? '40') ?? 40,
      loggedMinutesToday: int.tryParse(m['loggedMinutesToday'] ?? '28') ?? 28,
    );
  }
}
