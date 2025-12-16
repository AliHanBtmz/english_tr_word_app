// filepath: lib/src/data/db_service.dart
import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class DBService {
  DBService._();
  static final DBService instance = DBService._();

  static const _apiKeyStorageKey = 'gemini_api_key';
  final _secureStorage = const FlutterSecureStorage();

  Database? _db;

  // Named API key management
  static const _apiKeyNamesKey = '_api_key_names';
  static const _activeApiKeyNameKey = '_active_api_key_name';

  Future<void> init() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'english_words.db');

    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE words (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            text TEXT NOT NULL UNIQUE,
            translation TEXT,
            examples_json TEXT,
            created_at INTEGER
          );
        ''');

        await db.execute('''
          CREATE TABLE conversations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER,
            role TEXT,
            content TEXT,
            timestamp INTEGER
          );
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute("ALTER TABLE words ADD COLUMN examples_json TEXT;");
          } catch (_) {
            // ignore if already exists
          }
        }
      },
    );
  }

  Future<List<Map<String, dynamic>>> getWords() async {
    final db = _db;
    if (db == null) return [];
    final res = await db.query('words', orderBy: 'created_at DESC');
    return res;
  }

  Future<Map<String, dynamic>?> getWordById(int id) async {
    final db = _db;
    if (db == null) return null;
    final res = await db.query('words', where: 'id = ?', whereArgs: [id]);
    if (res.isEmpty) return null;
    return res.first;
  }

  Future<int> insertWord(String text) async {
    final db = _db;
    if (db == null) throw Exception('DB not initialized');
    final now = DateTime.now().millisecondsSinceEpoch;
    // Try to insert; if a unique constraint prevents insertion, fall back to fetching existing id
    try {
      final id = await db.insert('words', {'text': text, 'created_at': now}, conflictAlgorithm: ConflictAlgorithm.ignore);
      if (id == 0) {
        // likely ignored due to conflict; fetch existing id
        final res = await db.query('words', columns: ['id'], where: 'text = ?', whereArgs: [text]);
        if (res.isNotEmpty) return res.first['id'] as int;
      }
      return id;
    } catch (e) {
      // as a fallback try to get existing row
      final res = await db.query('words', columns: ['id'], where: 'text = ?', whereArgs: [text]);
      if (res.isNotEmpty) return res.first['id'] as int;
      rethrow;
    }
  }

  Future<void> updateCreatedAt(int id, int newTimestamp) async {
    final db = _db;
    if (db == null) throw Exception('DB not initialized');
    await db.update('words', {'created_at': newTimestamp}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int?> getMinCreatedAt() async {
    final db = _db;
    if (db == null) return null;
    final res = await db.rawQuery('SELECT MIN(created_at) as min_ts FROM words');
    if (res.isEmpty) return null;
    return res.first['min_ts'] as int?;
  }

  Future<void> updateTranslationAndExamples(int id, String translation, String examplesJson) async {
    final db = _db;
    if (db == null) throw Exception('DB not initialized');
    await db.update('words', {'translation': translation, 'examples_json': examplesJson}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveApiKey(String key) async {
    try {
      await _secureStorage.write(key: _apiKeyStorageKey, value: key);
    } catch (e) {
      // fallback to shared preferences if secure storage is not available
      try {
        final sp = await SharedPreferences.getInstance();
        await sp.setString(_apiKeyStorageKey, key);
        debugPrint('DBService.saveApiKey: secure storage failed, saved to SharedPreferences');
      } catch (e2) {
        debugPrint('DBService.saveApiKey: failed to save API key in both secure storage and SharedPreferences: $e2');
        rethrow;
      }
    }
  }

  Future<String?> getApiKey() async {
    try {
      final v = await _secureStorage.read(key: _apiKeyStorageKey);
      if (v != null && v.isNotEmpty) return v;
    } catch (e) {
      debugPrint('DBService.getApiKey: secure storage read failed: $e');
    }
    try {
      final sp = await SharedPreferences.getInstance();
      final v2 = sp.getString(_apiKeyStorageKey);
      return v2;
    } catch (e) {
      debugPrint('DBService.getApiKey: SharedPreferences read failed: $e');
    }
    return null;
  }

  // In-memory fallback when platform plugins aren't available (e.g., during tests or when plugin not registered)
  final Map<String, String?> _inMemoryNamedKeys = {};
  String? _inMemoryActiveName;

  Future<void> saveNamedApiKey(String name, String key) async {
    final secureKey = '${_apiKeyStorageKey}_$name';
    try {
      await _secureStorage.write(key: secureKey, value: key);
    } catch (e) {
      try {
        final sp = await SharedPreferences.getInstance();
        await sp.setString(secureKey, key);
        debugPrint('saveNamedApiKey: secure storage failed, saved to SharedPreferences');
      } catch (e2) {
        // Plugin not available or failed - use in-memory fallback
        debugPrint('saveNamedApiKey: SharedPreferences unavailable, using in-memory fallback: $e2');
        _inMemoryNamedKeys[name] = key;
      }
    }
    // persist name list
    try {
      final sp = await SharedPreferences.getInstance();
      final list = sp.getStringList(_apiKeyNamesKey) ?? [];
      if (!list.contains(name)) {
        list.add(name);
        await sp.setStringList(_apiKeyNamesKey, list);
      }
    } catch (e) {
      debugPrint('saveNamedApiKey: failed updating name list (SharedPreferences unavailable), storing name in-memory: $e');
      // fallback: ensure name present in in-memory map
      if (!_inMemoryNamedKeys.containsKey(name)) {
        _inMemoryNamedKeys[name] = null;
      }
    }
  }

  Future<Map<String, String?>> getNamedApiKeys() async {
    final result = <String, String?>{};
    try {
      final sp = await SharedPreferences.getInstance();
      final list = sp.getStringList(_apiKeyNamesKey) ?? [];
      for (final name in list) {
        final secureKey = '${_apiKeyStorageKey}_$name';
        String? value;
        try {
          value = await _secureStorage.read(key: secureKey);
        } catch (_) {}
        if (value == null) {
          try {
            value = sp.getString(secureKey);
          } catch (_) {}
        }
        result[name] = value;
      }
    } catch (e) {
      debugPrint('getNamedApiKeys error (SharedPreferences unavailable), using in-memory: $e');
      // return in-memory values
      result.addAll(_inMemoryNamedKeys);
    }
    return result;
  }

  Future<void> deleteNamedApiKey(String name) async {
    final secureKey = '${_apiKeyStorageKey}_$name';
    try {
      await _secureStorage.delete(key: secureKey);
    } catch (_) {}
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(secureKey);
      final list = sp.getStringList(_apiKeyNamesKey) ?? [];
      list.remove(name);
      await sp.setStringList(_apiKeyNamesKey, list);
      final active = sp.getString(_activeApiKeyNameKey);
      if (active == name) await sp.remove(_activeApiKeyNameKey);
    } catch (e) {
      debugPrint('deleteNamedApiKey error (SharedPreferences unavailable), removing from in-memory: $e');
      _inMemoryNamedKeys.remove(name);
      if (_inMemoryActiveName == name) _inMemoryActiveName = null;
    }
  }

  Future<void> setActiveApiKeyName(String? name) async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (name == null) {
        await sp.remove(_activeApiKeyNameKey);
      } else {
        await sp.setString(_activeApiKeyNameKey, name);
      }
    } catch (e) {
      debugPrint('setActiveApiKeyName error (SharedPreferences unavailable), storing in-memory: $e');
      _inMemoryActiveName = name;
    }
  }

  Future<String?> getActiveApiKeyName() async {
    try {
      final sp = await SharedPreferences.getInstance();
      return sp.getString(_activeApiKeyNameKey);
    } catch (e) {
      debugPrint('getActiveApiKeyName error (SharedPreferences unavailable), returning in-memory: $e');
      return _inMemoryActiveName;
    }
  }

  Future<String?> getActiveApiKey() async {
    try {
      final name = await getActiveApiKeyName();
      if (name == null) return null;
      final secureKey = '${_apiKeyStorageKey}_$name';
      try {
        final v = await _secureStorage.read(key: secureKey);
        if (v != null && v.isNotEmpty) return v;
      } catch (_) {}
      final sp = await SharedPreferences.getInstance();
      return sp.getString(secureKey);
    } catch (e) {
      debugPrint('getActiveApiKey error (SharedPreferences unavailable), returning in-memory: $e');
      final name = _inMemoryActiveName;
      if (name == null) return null;
      return _inMemoryNamedKeys[name];
    }
  }

  Future<int> deleteWord(int id) async {
    final db = _db;
    if (db == null) throw Exception('DB not initialized');
    return await db.delete('words', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getMessages(int wordId) async {
    final db = _db;
    if (db == null) return [];
    return await db.query('conversations', where: 'word_id = ?', whereArgs: [wordId], orderBy: 'timestamp ASC');
  }

  Future<void> insertMessage(int wordId, String role, String content) async {
    final db = _db;
    if (db == null) throw Exception('DB not initialized');
    await db.insert('conversations', {
      'word_id': wordId,
      'role': role,
      'content': content,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
}
