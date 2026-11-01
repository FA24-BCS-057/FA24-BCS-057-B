import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/member_model.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;
  static const String _webStorageKey = 'campus_vault_members_v1';

  static List<MemberModel> get defaultSeedMembers => const [
        MemberModel(
          id: 1,
          name: 'Samiya',
          email: 'samiya@gmail.com',
          age: 20,
          gender: 'Female',
          department: 'Computer Science',
          avatarColorHex: 0xFF4F46E5,
        ),
        MemberModel(
          id: 2,
          name: 'Ayesha Tariq',
          email: 'ayesha.tariq@cuivehari.edu.pk',
          age: 21,
          gender: 'Female',
          department: 'Software Engineering',
          avatarColorHex: 0xFFDB2777,
        ),
        MemberModel(
          id: 3,
          name: 'Bilal Mahmood',
          email: 'bilal.mahmood@gmail.com',
          age: 22,
          gender: 'Male',
          department: 'Artificial Intelligence',
          avatarColorHex: 0xFF0284C7,
        ),
      ];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = join(dbDir, 'campus_vault_members.db');

    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE members (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            age INTEGER NOT NULL,
            gender TEXT NOT NULL,
            department TEXT NOT NULL,
            imageBase64 TEXT,
            avatarColorHex INTEGER NOT NULL
          )
        ''');

        for (final seed in defaultSeedMembers) {
          final map = seed.toMap()..remove('id');
          await db.insert('members', map);
        }
      },
    );
  }

  Future<List<MemberModel>> _loadWebMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webStorageKey);
    if (raw == null) {
      await _saveWebMembers(defaultSeedMembers);
      return List<MemberModel>.from(defaultSeedMembers.reversed);
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((e) => MemberModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    items.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return items;
  }

  Future<void> _saveWebMembers(List<MemberModel> members) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(members.map((m) => m.toMap()).toList());
    await prefs.setString(_webStorageKey, encoded);
  }

  Future<int> insertMember(MemberModel member) async {
    if (kIsWeb) {
      final list = await _loadWebMembers();
      final maxId = list.isEmpty
          ? 0
          : list.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b);
      final assigned = member.copyWith(id: maxId + 1);
      list.add(assigned);
      await _saveWebMembers(list);
      return assigned.id!;
    }
    final db = await database;
    final map = member.toMap()..remove('id');
    return db.insert('members', map);
  }

  Future<List<MemberModel>> getMembers() async {
    if (kIsWeb) {
      return _loadWebMembers();
    }
    final db = await database;
    final rows = await db.query('members', orderBy: 'id DESC');
    return rows.map(MemberModel.fromMap).toList();
  }

  Future<int> updateMember(MemberModel member) async {
    if (kIsWeb) {
      final list = await _loadWebMembers();
      final idx = list.indexWhere((e) => e.id == member.id);
      if (idx == -1) return 0;
      list[idx] = member;
      await _saveWebMembers(list);
      return 1;
    }
    final db = await database;
    return db.update(
      'members',
      member.toMap(),
      where: 'id = ?',
      whereArgs: [member.id],
    );
  }

  Future<int> deleteMember(int id) async {
    if (kIsWeb) {
      final list = await _loadWebMembers();
      list.removeWhere((e) => e.id == id);
      await _saveWebMembers(list);
      return 1;
    }
    final db = await database;
    return db.delete('members', where: 'id = ?', whereArgs: [id]);
  }
}
