import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/recipe_model.dart';

class RecipeNote {
  final String id;
  final String recipeId;
  final String recipeName;
  final String content;
  final int updatedAt;
  final String syncStatus;

  const RecipeNote({
    required this.id,
    required this.recipeId,
    required this.recipeName,
    required this.content,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });

  RecipeNote copyWith({
    String? id,
    String? recipeId,
    String? recipeName,
    String? content,
    int? updatedAt,
    String? syncStatus,
  }) {
    return RecipeNote(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      recipeName: recipeName ?? this.recipeName,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'recipe_id': recipeId,
      'recipe_name': recipeName,
      'content': content,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
    };
  }

  factory RecipeNote.fromMap(Map<String, dynamic> map) {
    return RecipeNote(
      id: (map['id'] ?? '').toString(),
      recipeId: (map['recipe_id'] ?? '').toString(),
      recipeName: (map['recipe_name'] ?? '').toString(),
      content: (map['content'] ?? '').toString(),
      updatedAt: map['updated_at'] is int
          ? map['updated_at'] as int
          : int.tryParse((map['updated_at'] ?? '').toString()) ?? 0,
      syncStatus: (map['sync_status'] ?? 'pending').toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'recipeId': recipeId,
      'recipeName': recipeName,
      'content': content,
      'updatedAt': updatedAt,
    };
  }

  factory RecipeNote.fromFirestore(Map<String, dynamic> data, String docId) {
    return RecipeNote(
      id: (data['id'] ?? docId).toString(),
      recipeId: (data['recipeId'] ?? docId).toString(),
      recipeName: (data['recipeName'] ?? 'Resep').toString(),
      content: (data['content'] ?? '').toString(),
      updatedAt: data['updatedAt'] is int
          ? data['updatedAt'] as int
          : int.tryParse((data['updatedAt'] ?? '').toString()) ?? 0,
      syncStatus: 'synced',
    );
  }
}

class LocalStorageService {
  static const String _dbName = 'dapur_kos.db';
  static const int _dbVersion = 3;

  static const String tableFavorites = 'favorites';
  static const String tableSearchCache = 'search_cache';
  static const String tableNotes = 'notes';
  static const String tableTranslations = 'recipe_translations';
  static const String tableTitleTranslations = 'title_translations';

  static const String prefThemeMode = 'theme_mode';
  static const String prefSearchHistory = 'search_history';
  static const String prefCompactMode = 'compact_card_mode';

  Database? _db;
  SharedPreferences? _prefs;
  final String? _customDbPath;

  LocalStorageService({
    Database? database,
    this._prefs,
    this._customDbPath,
  }) : _db = database;

  Future<SharedPreferences> get _preferences async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final path = _customDbPath ?? p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: createTables,
      onUpgrade: onUpgrade,
    );
    return _db!;
  }

  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableFavorites (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        area TEXT NOT NULL,
        instructions TEXT NOT NULL,
        thumbnail TEXT NOT NULL,
        youtube_url TEXT NOT NULL,
        ingredients TEXT NOT NULL,
        personal_note TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        translated_json TEXT,
        cook_time TEXT,
        estimated_cost TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSearchCache (
        cache_key TEXT PRIMARY KEY,
        query TEXT NOT NULL,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableNotes (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        recipe_name TEXT NOT NULL,
        content TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableTranslations (
        recipe_id TEXT PRIMARY KEY,
        translated_json TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableTitleTranslations (
        recipe_id TEXT PRIMARY KEY,
        translated_name TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      final columns = await db.rawQuery('PRAGMA table_info($tableFavorites)');
      final hasTranslatedJson = columns.any(
        (col) => col['name'] == 'translated_json',
      );
      if (!hasTranslatedJson) {
        await db.execute(
          'ALTER TABLE $tableFavorites ADD COLUMN translated_json TEXT',
        );
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableTranslations (
          recipe_id TEXT PRIMARY KEY,
          translated_json TEXT NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      final columns = await db.rawQuery('PRAGMA table_info($tableFavorites)');
      final hasCookTime = columns.any((col) => col['name'] == 'cook_time');
      final hasEstimatedCost = columns.any(
        (col) => col['name'] == 'estimated_cost',
      );
      if (!hasCookTime) {
        await db.execute(
          'ALTER TABLE $tableFavorites ADD COLUMN cook_time TEXT',
        );
      }
      if (!hasEstimatedCost) {
        await db.execute(
          'ALTER TABLE $tableFavorites ADD COLUMN estimated_cost TEXT',
        );
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableTitleTranslations (
          recipe_id TEXT PRIMARY KEY,
          translated_name TEXT NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    }
  }

  // ---------------- SharedPreferences ----------------

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _preferences;
    final raw = prefs.getString(prefThemeMode) ?? 'system';
    switch (raw) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _preferences;
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await prefs.setString(prefThemeMode, value);
  }

  Future<List<String>> getSearchHistory() async {
    final prefs = await _preferences;
    return List<String>.from(prefs.getStringList(prefSearchHistory) ?? []);
  }

  Future<List<String>> addSearchHistory(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return getSearchHistory();
    final prefs = await _preferences;
    final current = List<String>.from(
      prefs.getStringList(prefSearchHistory) ?? [],
    );
    current.removeWhere((item) => item.toLowerCase() == cleaned.toLowerCase());
    current.insert(0, cleaned);
    if (current.length > 10) {
      current.removeRange(10, current.length);
    }
    await prefs.setStringList(prefSearchHistory, current);
    return current;
  }

  Future<void> removeSearchHistory(String query) async {
    final prefs = await _preferences;
    final current = List<String>.from(
      prefs.getStringList(prefSearchHistory) ?? [],
    );
    current.removeWhere((item) => item.toLowerCase() == query.toLowerCase());
    await prefs.setStringList(prefSearchHistory, current);
  }

  Future<void> clearSearchHistory() async {
    final prefs = await _preferences;
    await prefs.remove(prefSearchHistory);
  }

  Future<bool> getCompactMode() async {
    final prefs = await _preferences;
    return prefs.getBool(prefCompactMode) ?? false;
  }

  Future<void> setCompactMode(bool value) async {
    final prefs = await _preferences;
    await prefs.setBool(prefCompactMode, value);
  }

  // ---------------- SQLite: Favorites ----------------

  Future<void> upsertFavorite(
    Recipe recipe, {
    String syncStatus = 'pending',
  }) async {
    final db = await database;
    final row = recipe.toMap()..['sync_status'] = syncStatus;
    await db.insert(
      tableFavorites,
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteFavorite(String recipeId) async {
    final db = await database;
    await db.delete(
      tableFavorites,
      where: 'id = ?',
      whereArgs: [recipeId],
    );
  }

  Future<List<Recipe>> getFavorites() async {
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      orderBy: 'updated_at DESC',
    );
    return rows.map(Recipe.fromMap).toList();
  }

  Future<List<Recipe>> getPendingFavorites() async {
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      where: 'sync_status = ?',
      whereArgs: ['pending'],
    );
    return rows.map(Recipe.fromMap).toList();
  }

  Future<void> markFavoriteSynced(String recipeId) async {
    final db = await database;
    await db.update(
      tableFavorites,
      {'sync_status': 'synced'},
      where: 'id = ?',
      whereArgs: [recipeId],
    );
  }

  // ---------------- SQLite: Search Cache ----------------

  Future<void> saveSearchCache(
    String cacheKey,
    String query,
    List<Recipe> recipes,
  ) async {
    final db = await database;
    final payload = jsonEncode(recipes.map((r) => r.toJson()).toList());
    await db.insert(
      tableSearchCache,
      {
        'cache_key': cacheKey,
        'query': query,
        'payload': payload,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Recipe>> getSearchCache(String cacheKey) async {
    final db = await database;
    final rows = await db.query(
      tableSearchCache,
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) return [];
    final rawPayload = rows.first['payload']?.toString() ?? '';
    if (rawPayload.isEmpty) return [];
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(Recipe.fromJson)
            .toList();
      }
    } catch (_) {
      return [];
    }
    return [];
  }

  Future<List<Recipe>> getLatestSearchCache() async {
    final db = await database;
    final rows = await db.query(
      tableSearchCache,
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return [];
    final rawPayload = rows.first['payload']?.toString() ?? '';
    if (rawPayload.isEmpty) return [];
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(Recipe.fromJson)
            .toList();
      }
    } catch (_) {
      return [];
    }
    return [];
  }

  // ---------------- SQLite: Notes ----------------

  Future<void> upsertNote(RecipeNote note) async {
    final db = await database;
    await db.insert(
      tableNotes,
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteNote(String id) async {
    final db = await database;
    await db.delete(
      tableNotes,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<RecipeNote>> getNotes() async {
    final db = await database;
    final rows = await db.query(
      tableNotes,
      orderBy: 'updated_at DESC',
    );
    return rows.map(RecipeNote.fromMap).toList();
  }

  Future<RecipeNote?> getNoteByRecipeId(String recipeId) async {
    final db = await database;
    final rows = await db.query(
      tableNotes,
      where: 'recipe_id = ?',
      whereArgs: [recipeId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RecipeNote.fromMap(rows.first);
  }

  Future<List<RecipeNote>> getPendingNotes() async {
    final db = await database;
    final rows = await db.query(
      tableNotes,
      where: 'sync_status = ?',
      whereArgs: ['pending'],
    );
    return rows.map(RecipeNote.fromMap).toList();
  }

  Future<void> markNoteSynced(String id) async {
    final db = await database;
    await db.update(
      tableNotes,
      {'sync_status': 'synced'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;
    final favCount = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM $tableFavorites WHERE sync_status = ?",
            ['pending'],
          ),
        ) ??
        0;
    final noteCount = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM $tableNotes WHERE sync_status = ?",
            ['pending'],
          ),
        ) ??
        0;
    return favCount + noteCount;
  }

  // ---------------- SQLite: Translations ----------------

  Future<void> saveTranslatedRecipe(
    String recipeId,
    Recipe translatedRecipe,
  ) async {
    final db = await database;
    final encoded = jsonEncode(translatedRecipe.toJson());
    await db.insert(
      tableTranslations,
      {
        'recipe_id': recipeId,
        'translated_json': encoded,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.update(
      tableFavorites,
      {'translated_json': encoded},
      where: 'id = ?',
      whereArgs: [recipeId],
    );
  }

  Future<Recipe?> getTranslatedRecipe(String recipeId) async {
    final db = await database;
    final rows = await db.query(
      tableTranslations,
      where: 'recipe_id = ?',
      whereArgs: [recipeId],
      limit: 1,
    );
    String? rawJson =
        rows.isNotEmpty ? rows.first['translated_json']?.toString() : null;

    if (rawJson == null || rawJson.isEmpty) {
      final favRows = await db.query(
        tableFavorites,
        columns: ['translated_json'],
        where: 'id = ?',
        whereArgs: [recipeId],
        limit: 1,
      );
      if (favRows.isNotEmpty) {
        rawJson = favRows.first['translated_json']?.toString();
      }
    }

    if (rawJson == null || rawJson.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        return Recipe.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> saveTranslatedTitle(
    String recipeId,
    String translatedName,
  ) async {
    final db = await database;
    await db.insert(
      tableTitleTranslations,
      {
        'recipe_id': recipeId,
        'translated_name': translatedName,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, String>> getAllTranslatedTitles() async {
    final db = await database;
    final rows = await db.query(tableTitleTranslations);
    final result = <String, String>{};
    for (final row in rows) {
      final id = row['recipe_id']?.toString() ?? '';
      final name = row['translated_name']?.toString() ?? '';
      if (id.isNotEmpty && name.isNotEmpty) {
        result[id] = name;
      }
    }
    return result;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
