import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/patient_model.dart';

class ClinicDbHelper {
  ClinicDbHelper._internal();

  static final ClinicDbHelper instance = ClinicDbHelper._internal();
  static Database? _database;

  static const String _webPatientsKey = 'medicare_patients_v1';
  static const String _webFilesKey = 'medicare_files_v1';

  static List<PatientRecord> get initialPatients => const [
        PatientRecord(
          id: 1,
          name: 'Amina Siddiqui',
          age: 34,
          gender: 'Female',
          bloodGroup: 'B+',
          phone: '+92 301 4489120',
          diagnosis: 'Hypertension & Sinus Tachycardia',
          status: 'Critical',
          notes:
              'BP 150/95 mmHg. Prescribed beta-blocker therapy; review ECG & lipid panel.',
          lastVisit: '31 Oct 2026',
        ),
        PatientRecord(
          id: 2,
          name: 'Tariq Mehmood',
          age: 48,
          gender: 'Male',
          bloodGroup: 'O+',
          phone: '+92 321 7762341',
          diagnosis: 'Type-2 Diabetes Mellitus',
          status: 'Follow-Up',
          notes:
              'HbA1c improved from 8.1% to 6.9%. Continue Metformin 500mg BD.',
          lastVisit: '29 Oct 2026',
        ),
        PatientRecord(
          id: 3,
          name: 'Nadia Hassan',
          age: 26,
          gender: 'Female',
          bloodGroup: 'A+',
          phone: '+92 333 9182734',
          diagnosis: 'Seasonal Allergic Bronchitis',
          status: 'Outpatient',
          notes: 'Chest auscultation clear. Prescribed inhaler as needed.',
          lastVisit: '27 Oct 2026',
        ),
      ];

  static List<PatientAttachment> get initialFiles => const [
        PatientAttachment(
          id: 1,
          patientId: 1,
          fileName: 'Chest_XRay_PA_View.png',
          fileType: 'Image',
          category: 'X-Ray / Scan',
          sizeLabel: '1.4 MB',
          uploadedDate: '31 Oct 2026',
        ),
        PatientAttachment(
          id: 2,
          patientId: 1,
          fileName: 'ECG_12Lead_Summary.pdf',
          fileType: 'Document',
          category: 'Lab Report',
          sizeLabel: '420 KB',
          uploadedDate: '31 Oct 2026',
        ),
        PatientAttachment(
          id: 3,
          patientId: 1,
          fileName: 'Cardiology_Prescription_Rx.pdf',
          fileType: 'Document',
          category: 'Prescription',
          sizeLabel: '185 KB',
          uploadedDate: '30 Oct 2026',
        ),
        PatientAttachment(
          id: 4,
          patientId: 2,
          fileName: 'HbA1c_Fasting_Glucose_Lab.pdf',
          fileType: 'Document',
          category: 'Lab Report',
          sizeLabel: '310 KB',
          uploadedDate: '29 Oct 2026',
        ),
      ];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbFolder = await getDatabasesPath();
    final dbPath = join(dbFolder, 'medicare_clinic_057.db');

    return openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE patients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            age INTEGER NOT NULL,
            gender TEXT NOT NULL,
            bloodGroup TEXT NOT NULL,
            phone TEXT NOT NULL,
            diagnosis TEXT NOT NULL,
            status TEXT NOT NULL,
            notes TEXT NOT NULL,
            lastVisit TEXT NOT NULL,
            avatarBase64 TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE patient_files (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            patientId INTEGER NOT NULL,
            fileName TEXT NOT NULL,
            fileType TEXT NOT NULL,
            category TEXT NOT NULL,
            sizeLabel TEXT NOT NULL,
            uploadedDate TEXT NOT NULL,
            base64Data TEXT,
            FOREIGN KEY (patientId) REFERENCES patients (id) ON DELETE CASCADE
          )
        ''');

        for (final p in initialPatients) {
          final map = p.toMap()..remove('id');
          await db.insert('patients', map);
        }
        for (final f in initialFiles) {
          final map = f.toMap()..remove('id');
          await db.insert('patient_files', map);
        }
      },
    );
  }

  // Web storage helpers
  Future<List<PatientRecord>> _getWebPatients() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webPatientsKey);
    if (raw == null) {
      await _saveWebPatients(initialPatients);
      await _saveWebFiles(initialFiles);
      return List<PatientRecord>.from(initialPatients);
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PatientRecord.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _saveWebPatients(List<PatientRecord> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webPatientsKey,
      jsonEncode(list.map((e) => e.toMap()).toList()),
    );
  }

  Future<List<PatientAttachment>> _getWebFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webFilesKey);
    if (raw == null) {
      await _saveWebFiles(initialFiles);
      return List<PatientAttachment>.from(initialFiles);
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) =>
            PatientAttachment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _saveWebFiles(List<PatientAttachment> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _webFilesKey,
      jsonEncode(list.map((e) => e.toMap()).toList()),
    );
  }

  // Patient CRUD
  Future<int> insertPatient(PatientRecord patient) async {
    if (kIsWeb) {
      final list = await _getWebPatients();
      final nextId = list.isEmpty
          ? 1
          : list.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      list.insert(0, patient.copyWith(id: nextId));
      await _saveWebPatients(list);
      return nextId;
    }
    final db = await database;
    final map = patient.toMap()..remove('id');
    return db.insert('patients', map);
  }

  Future<List<PatientRecord>> getAllPatients() async {
    if (kIsWeb) return _getWebPatients();
    final db = await database;
    final rows = await db.query('patients', orderBy: 'id DESC');
    return rows.map(PatientRecord.fromMap).toList();
  }

  Future<int> updatePatient(PatientRecord patient) async {
    if (kIsWeb) {
      final list = await _getWebPatients();
      final idx = list.indexWhere((e) => e.id == patient.id);
      if (idx == -1) return 0;
      list[idx] = patient;
      await _saveWebPatients(list);
      return 1;
    }
    final db = await database;
    return db.update(
      'patients',
      patient.toMap(),
      where: 'id = ?',
      whereArgs: [patient.id],
    );
  }

  Future<int> deletePatient(int id) async {
    if (kIsWeb) {
      final list = await _getWebPatients();
      list.removeWhere((e) => e.id == id);
      await _saveWebPatients(list);
      final files = await _getWebFiles();
      files.removeWhere((f) => f.patientId == id);
      await _saveWebFiles(files);
      return 1;
    }
    final db = await database;
    await db.delete('patient_files', where: 'patientId = ?', whereArgs: [id]);
    return db.delete('patients', where: 'id = ?', whereArgs: [id]);
  }

  // File & Image Attachment CRUD
  Future<List<PatientAttachment>> getFilesForPatient(int patientId) async {
    if (kIsWeb) {
      final all = await _getWebFiles();
      return all.where((f) => f.patientId == patientId).toList();
    }
    final db = await database;
    final rows = await db.query(
      'patient_files',
      where: 'patientId = ?',
      whereArgs: [patientId],
      orderBy: 'id DESC',
    );
    return rows.map(PatientAttachment.fromMap).toList();
  }

  Future<int> getTotalFilesCount() async {
    if (kIsWeb) {
      final all = await _getWebFiles();
      return all.length;
    }
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as cnt FROM patient_files');
    return (res.first['cnt'] as int?) ?? 0;
  }

  Future<int> addAttachment(PatientAttachment file) async {
    if (kIsWeb) {
      final all = await _getWebFiles();
      final nextId = all.isEmpty
          ? 1
          : all.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      all.insert(
        0,
        PatientAttachment(
          id: nextId,
          patientId: file.patientId,
          fileName: file.fileName,
          fileType: file.fileType,
          category: file.category,
          sizeLabel: file.sizeLabel,
          uploadedDate: file.uploadedDate,
          base64Data: file.base64Data,
        ),
      );
      await _saveWebFiles(all);
      return nextId;
    }
    final db = await database;
    final map = file.toMap()..remove('id');
    return db.insert('patient_files', map);
  }

  Future<int> deleteAttachment(int id) async {
    if (kIsWeb) {
      final all = await _getWebFiles();
      all.removeWhere((f) => f.id == id);
      await _saveWebFiles(all);
      return 1;
    }
    final db = await database;
    return db.delete('patient_files', where: 'id = ?', whereArgs: [id]);
  }
}
