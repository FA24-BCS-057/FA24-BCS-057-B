import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import 'editorial_seed_generator.dart';

class AtelierDbEngine057 {
  AtelierDbEngine057._();
  static final AtelierDbEngine057 shared = AtelierDbEngine057._();

  Database? _conn;
  bool _bootstrapped = false;

  static const String _wDocs = 'atelier057_manuscripts_v1';
  static const String _wPins = 'atelier057_pins_v1';
  static const String _wMarkup = 'atelier057_markup_v1';
  static const String _wCols = 'atelier057_collections_v1';
  static const String _wLedger = 'atelier057_ledger_v1';
  static const String _wPrefs = 'atelier057_prefs_v1';

  Future<Database> get db async {
    if (_conn != null) return _conn!;
    final folder = await getDatabasesPath();
    final dbFile = p.join(folder, 'atelier_reader_057.db');
    _conn = await openDatabase(
      dbFile,
      version: 1,
      onCreate: (db, _) => buildTables(db),
    );
    return _conn!;
  }

  static Future<void> buildTables(Database db) async {
    await db.execute('''
      CREATE TABLE manuscripts_057 (
        doc_uid TEXT PRIMARY KEY,
        display_title TEXT NOT NULL,
        raw_filename TEXT NOT NULL,
        local_uri TEXT,
        encoded_payload TEXT,
        byte_length INTEGER NOT NULL,
        total_sheets INTEGER NOT NULL,
        resume_sheet INTEGER NOT NULL DEFAULT 1,
        pinned_fav INTEGER NOT NULL DEFAULT 0,
        camera_origin INTEGER NOT NULL DEFAULT 0,
        collection_key TEXT NOT NULL DEFAULT 'col_academic',
        category_label TEXT NOT NULL DEFAULT 'Academic',
        summary_note TEXT NOT NULL DEFAULT '',
        added_iso TEXT NOT NULL,
        edited_iso TEXT NOT NULL,
        viewed_iso TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sheet_pins_057 (
        pin_id TEXT PRIMARY KEY,
        doc_uid TEXT NOT NULL,
        doc_title TEXT NOT NULL,
        sheet_number INTEGER NOT NULL,
        heading TEXT NOT NULL,
        remark TEXT NOT NULL DEFAULT '',
        saved_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE markup_strokes_057 (
        stroke_id TEXT PRIMARY KEY,
        doc_uid TEXT NOT NULL,
        sheet_number INTEGER NOT NULL,
        kind TEXT NOT NULL,
        argb_color INTEGER NOT NULL,
        note_body TEXT NOT NULL DEFAULT '',
        pts_encoded TEXT,
        box_encoded TEXT,
        created_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE collections_057 (
        collection_key TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL DEFAULT '',
        tint_argb INTEGER NOT NULL,
        created_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE activity_ledger_057 (
        entry_id TEXT PRIMARY KEY,
        doc_uid TEXT NOT NULL,
        doc_title TEXT NOT NULL,
        sheet_visited INTEGER NOT NULL,
        total_sheets INTEGER NOT NULL,
        minutes_spent INTEGER NOT NULL DEFAULT 5,
        logged_iso TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE studio_prefs_057 (
        k TEXT PRIMARY KEY,
        v TEXT NOT NULL
      )
    ''');
  }

  Future<void> bootstrapIfEmpty() async {
    if (_bootstrapped) return;
    final current = await queryManuscripts();
    if (current.isNotEmpty) {
      _bootstrapped = true;
      return;
    }

    final now = DateTime.now();
    final cols = [
      CollectionBox057(
        collectionKey: 'col_academic',
        title: 'Academic Papers',
        subtitle: 'Coursework, Persistence & CS Theory',
        tintArgb: 0xFF047857,
        createdAt: now,
      ),
      CollectionBox057(
        collectionKey: 'col_design',
        title: 'Design & Editorial UX',
        subtitle: 'Typography, Contrast & Layout Guides',
        tintArgb: 0xFF0F766E,
        createdAt: now,
      ),
      CollectionBox057(
        collectionKey: 'col_business',
        title: 'Business & Strategy',
        subtitle: 'Executive Digests & Quarterly Reviews',
        tintArgb: 0xFF0D9488,
        createdAt: now,
      ),
      CollectionBox057(
        collectionKey: 'col_scans',
        title: 'Emerald Scans',
        subtitle: 'Camera Handouts & Seminar Captures',
        tintArgb: 0xFF10B981,
        createdAt: now,
      ),
    ];
    for (final c in cols) {
      await putCollection(c);
    }

    final seeds = await EditorialSeedGenerator057.generateCuratedLibrary();
    for (var i = 0; i < seeds.length; i++) {
      final s = seeds[i];
      final ms = ManuscriptEntity057(
        uid: s.uid,
        displayTitle: s.title,
        rawFilename: s.filename,
        encodedPayload: base64Encode(s.pdfBytes),
        byteLength: s.pdfBytes.length,
        totalSheets: s.pageTotal,
        resumeSheet: s.resumeSheet,
        pinnedFavorite: s.favorite,
        cameraOrigin: s.scanned,
        collectionKey: s.collectionKey,
        categoryLabel: s.category,
        summaryNote: s.summary,
        addedAt: now.subtract(Duration(days: 6 - i)),
        editedAt: now.subtract(Duration(hours: 5 * (i + 1))),
        viewedAt: now.subtract(Duration(hours: 2 * (i + 1))),
      );
      await putManuscript(ms);
      await logSession(
        ReadingSession057(
          entryId: 'ses_seed_$i',
          docUid: ms.uid,
          docTitle: ms.displayTitle,
          sheetVisited: ms.resumeSheet,
          totalSheets: ms.totalSheets,
          minutesSpent: 7 + i * 3,
          loggedAt: ms.viewedAt!,
        ),
      );
    }

    await putPin(
      SheetPin057(
        pinId: 'pin_057_1',
        docUid: 'ms_057_ux',
        docTitle: 'Human-Centered Mobile UX & Typography',
        sheetNumber: 4,
        heading: 'Non-Destructive Marginalia Pattern',
        remark: 'Cite this principle during Lab Mid presentation.',
        savedAt: now.subtract(const Duration(hours: 2)),
      ),
    );
    await putPin(
      SheetPin057(
        pinId: 'pin_057_2',
        docUid: 'ms_057_db',
        docTitle: 'Enterprise Relational Persistence Patterns',
        sheetNumber: 2,
        heading: 'Habit Ring & Session Ledger Schema',
        remark: 'SQLite foreign key lookup notes.',
        savedAt: now.subtract(const Duration(hours: 4)),
      ),
    );

    await putMarkup(
      MarkupStroke057(
        strokeId: 'mk_057_1',
        docUid: 'ms_057_ux',
        sheetNumber: 1,
        kind: MarkupKind057.highlight,
        argbColor: 0xFF34D399,
        noteBody: 'Calm soft-white reading surface',
        unitBounds: const Rect.fromLTWH(0.09, 0.29, 0.76, 0.042),
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
    );

    _bootstrapped = true;
  }

  Future<List<ManuscriptEntity057>> queryManuscripts() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wDocs);
      if (raw == null) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => ManuscriptEntity057.fromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final d = await db;
    final rows = await d.query('manuscripts_057', orderBy: 'added_iso DESC');
    return rows.map(ManuscriptEntity057.fromRow).toList();
  }

  Future<void> putManuscript(ManuscriptEntity057 item) async {
    if (kIsWeb) {
      final list = await queryManuscripts();
      final i = list.indexWhere((x) => x.uid == item.uid);
      if (i >= 0) {
        list[i] = item;
      } else {
        list.insert(0, item);
      }
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_wDocs, jsonEncode(list.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.insert(
      'manuscripts_057',
      item.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeManuscript(String uid) async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final list = await queryManuscripts()..removeWhere((x) => x.uid == uid);
      await sp.setString(_wDocs, jsonEncode(list.map((e) => e.toRow()).toList()));
      final pins = await queryPins()..removeWhere((p) => p.docUid == uid);
      await sp.setString(_wPins, jsonEncode(pins.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.delete('manuscripts_057', where: 'doc_uid = ?', whereArgs: [uid]);
    await d.delete('sheet_pins_057', where: 'doc_uid = ?', whereArgs: [uid]);
    await d.delete('markup_strokes_057', where: 'doc_uid = ?', whereArgs: [uid]);
  }

  Future<List<SheetPin057>> queryPins() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wPins);
      if (raw == null) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => SheetPin057.fromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final d = await db;
    final rows = await d.query('sheet_pins_057', orderBy: 'saved_iso DESC');
    return rows.map(SheetPin057.fromRow).toList();
  }

  Future<void> putPin(SheetPin057 pin) async {
    if (kIsWeb) {
      final list = await queryPins();
      final idx = list.indexWhere((x) => x.pinId == pin.pinId);
      if (idx >= 0) {
        list[idx] = pin;
      } else {
        list.insert(0, pin);
      }
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_wPins, jsonEncode(list.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.insert(
      'sheet_pins_057',
      pin.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deletePin(String pinId) async {
    if (kIsWeb) {
      final list = await queryPins()..removeWhere((x) => x.pinId == pinId);
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_wPins, jsonEncode(list.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.delete('sheet_pins_057', where: 'pin_id = ?', whereArgs: [pinId]);
  }

  Future<List<MarkupStroke057>> queryMarkups(String docUid) async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wMarkup);
      if (raw == null) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => MarkupStroke057.fromRow(Map<String, dynamic>.from(e as Map)))
          .where((m) => m.docUid == docUid)
          .toList();
    }
    final d = await db;
    final rows = await d.query(
      'markup_strokes_057',
      where: 'doc_uid = ?',
      whereArgs: [docUid],
      orderBy: 'created_iso ASC',
    );
    return rows.map(MarkupStroke057.fromRow).toList();
  }

  Future<void> putMarkup(MarkupStroke057 stroke) async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wMarkup);
      final all = raw == null
          ? <MarkupStroke057>[]
          : (jsonDecode(raw) as List<dynamic>)
              .map((e) => MarkupStroke057.fromRow(Map<String, dynamic>.from(e as Map)))
              .toList();
      final idx = all.indexWhere((x) => x.strokeId == stroke.strokeId);
      if (idx >= 0) {
        all[idx] = stroke;
      } else {
        all.add(stroke);
      }
      await sp.setString(_wMarkup, jsonEncode(all.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.insert(
      'markup_strokes_057',
      stroke.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMarkup(String strokeId) async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wMarkup);
      if (raw == null) return;
      final kept = (jsonDecode(raw) as List<dynamic>)
          .map((e) => MarkupStroke057.fromRow(Map<String, dynamic>.from(e as Map)))
          .where((x) => x.strokeId != strokeId)
          .toList();
      await sp.setString(_wMarkup, jsonEncode(kept.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.delete(
      'markup_strokes_057',
      where: 'stroke_id = ?',
      whereArgs: [strokeId],
    );
  }

  Future<List<CollectionBox057>> queryCollections() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wCols);
      if (raw == null) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => CollectionBox057.fromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final d = await db;
    final rows = await d.query('collections_057', orderBy: 'created_iso ASC');
    return rows.map(CollectionBox057.fromRow).toList();
  }

  Future<void> putCollection(CollectionBox057 col) async {
    if (kIsWeb) {
      final list = await queryCollections();
      final idx = list.indexWhere((c) => c.collectionKey == col.collectionKey);
      if (idx >= 0) {
        list[idx] = col;
      } else {
        list.add(col);
      }
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_wCols, jsonEncode(list.map((e) => e.toRow()).toList()));
      return;
    }
    final d = await db;
    await d.insert(
      'collections_057',
      col.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ReadingSession057>> querySessions() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wLedger);
      if (raw == null) return [];
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => ReadingSession057.fromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final d = await db;
    final rows =
        await d.query('activity_ledger_057', orderBy: 'logged_iso DESC', limit: 40);
    return rows.map(ReadingSession057.fromRow).toList();
  }

  Future<void> logSession(ReadingSession057 session) async {
    if (kIsWeb) {
      final list = await querySessions();
      list.removeWhere((x) => x.docUid == session.docUid);
      list.insert(0, session);
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
        _wLedger,
        jsonEncode(list.take(40).map((e) => e.toRow()).toList()),
      );
      return;
    }
    final d = await db;
    await d.insert(
      'activity_ledger_057',
      session.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> wipeSessions() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_wLedger);
      return;
    }
    final d = await db;
    await d.delete('activity_ledger_057');
  }

  Future<StudioPreferences057> loadPreferences() async {
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_wPrefs);
      if (raw == null) return const StudioPreferences057();
      return StudioPreferences057.fromMap(
        Map<String, String>.from(jsonDecode(raw) as Map),
      );
    }
    final d = await db;
    final rows = await d.query('studio_prefs_057');
    if (rows.isEmpty) return const StudioPreferences057();
    final map = <String, String>{};
    for (final r in rows) {
      map[r['k'] as String] = r['v'] as String;
    }
    return StudioPreferences057.fromMap(map);
  }

  Future<void> savePreferences(StudioPreferences057 prefs) async {
    final map = prefs.toMap();
    if (kIsWeb) {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_wPrefs, jsonEncode(map));
      return;
    }
    final d = await db;
    final batch = d.batch();
    map.forEach((key, val) {
      batch.insert(
        'studio_prefs_057',
        {'k': key, 'v': val},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    await batch.commit(noResult: true);
  }
}
