import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session_record.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;
  static const String _webKey = 'smartchair_sessions';

  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database;
    _database = await _initDatabase();
    return _database;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'smartchair_v2.db');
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
            is_demo INTEGER
          )
        ''');
      },
    );
  }

  Future<void> insertSession(SessionRecord session) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final List<String> sessionsJson = prefs.getStringList(_webKey) ?? [];
      
      // Create a map and ensure it has a pseudo-id for web
      final map = session.toMap();
      if (map['id'] == null) {
        map['id'] = DateTime.now().millisecondsSinceEpoch;
      }
      
      sessionsJson.add(jsonEncode(map));
      await prefs.setStringList(_webKey, sessionsJson);
      return;
    }
    
    final db = await database;
    await db?.insert('sessions', session.toMap());
  }

  Future<List<SessionRecord>> getSessions() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final List<String> sessionsJson = prefs.getStringList(_webKey) ?? [];
      
      final sessions = sessionsJson.map((s) {
        return SessionRecord.fromMap(jsonDecode(s) as Map<String, dynamic>);
      }).toList();
      
      // Sort by date descending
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
      
      final updatedJson = sessionsJson.where((s) {
        final map = jsonDecode(s) as Map<String, dynamic>;
        return map['id'] != id;
      }).toList();
      
      await prefs.setStringList(_webKey, updatedJson);
      return;
    }

    final db = await database;
    await db?.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }
}
