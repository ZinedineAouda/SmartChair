import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session_record.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  static const String _webKey = 'smartchair_sessions';

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database;
    _database = await _initDatabase();
    return _database;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'smartchair_v7.db'); // Bumped to v7
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sessions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT,
            duration_sec INTEGER,
            avg_heartrate REAL,
            movement_rate REAL,
            stress_index REAL,

            max_heartrate INTEGER,
            abnormal_moves INTEGER,
            is_demo INTEGER,
            child_name TEXT,
            notes TEXT,
            raw_readings TEXT
          )
        ''');
      },
    );
  }

  Future<int> insertSession(SessionRecord session) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final List<String> sessionsJson = prefs.getStringList(_webKey) ?? [];
      final map = session.toMap();
      int id = DateTime.now().millisecondsSinceEpoch;
      map['id'] = id;
      sessionsJson.add(jsonEncode(map));
      await prefs.setStringList(_webKey, sessionsJson);
      return id;
    }
    
    final db = await database;
    return await db?.insert('sessions', session.toMap()) ?? 0;
  }

  Future<List<SessionRecord>> getAllSessions() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final List<String> sessionsJson = prefs.getStringList(_webKey) ?? [];
      final sessions = sessionsJson.map((s) => SessionRecord.fromMap(jsonDecode(s))).toList();
      sessions.sort((a, b) => b.date.compareTo(a.date));
      return sessions;
    }

    final db = await database;
    final List<Map<String, dynamic>> maps = await db?.query('sessions', orderBy: 'date DESC') ?? [];
    return List.generate(maps.length, (i) => SessionRecord.fromMap(maps[i]));
  }

  Future<void> deleteSession(int id) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final List<String> sessionsJson = prefs.getStringList(_webKey) ?? [];
      final updated = sessionsJson.where((s) => jsonDecode(s)['id'] != id).toList();
      await prefs.setStringList(_webKey, updated);
      return;
    }

    final db = await database;
    await db?.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }
}