import 'package:dapur_kos/models/recipe_model.dart';
import 'package:dapur_kos/services/translation_service.dart';
import 'package:dapur_kos/storage/local_storage_service.dart';
import 'package:flutter/material.dart';

/// Fake in-memory storage untuk unit test tanpa menyentuh SQLite/disk.
class InMemoryLocalStorage extends LocalStorageService {
  ThemeMode _theme = ThemeMode.system;
  bool _compact = false;
  List<String> _history = [];
  final List<Recipe> _favs = [];
  final List<RecipeNote> _notes = [];
  final Map<String, List<Recipe>> _searchCache = {};
  final Map<String, Recipe> _translatedRecipes = {};
  final Map<String, String> _translatedTitles = {};

  @override
  Future<ThemeMode> getThemeMode() async => _theme;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async => _theme = mode;

  @override
  Future<bool> getCompactMode() async => _compact;

  @override
  Future<void> setCompactMode(bool value) async => _compact = value;

  @override
  Future<List<String>> getSearchHistory() async => List.from(_history);

  @override
  Future<List<String>> addSearchHistory(String query) async {
    _history.removeWhere((e) => e.toLowerCase() == query.toLowerCase());
    _history.insert(0, query);
    return List.from(_history);
  }

  @override
  Future<void> removeSearchHistory(String query) async {
    _history.removeWhere((e) => e.toLowerCase() == query.toLowerCase());
  }

  @override
  Future<void> clearSearchHistory() async => _history = [];

  @override
  Future<List<Recipe>> getFavorites() async => List.from(_favs);

  @override
  Future<void> upsertFavorite(
    Recipe recipe, {
    String syncStatus = 'pending',
  }) async {
    _favs.removeWhere((r) => r.id == recipe.id);
    _favs.insert(0, recipe);
  }

  @override
  Future<void> deleteFavorite(String recipeId) async {
    _favs.removeWhere((r) => r.id == recipeId);
  }

  @override
  Future<List<RecipeNote>> getNotes() async => List.from(_notes);

  @override
  Future<void> upsertNote(RecipeNote note) async {
    _notes.removeWhere((n) => n.id == note.id);
    _notes.insert(0, note);
  }

  @override
  Future<void> deleteNote(String id) async {
    _notes.removeWhere((n) => n.id == id);
  }

  @override
  Future<int> getPendingSyncCount() async =>
      _favs.length + _notes.where((n) => n.syncStatus == 'pending').length;

  @override
  Future<List<Recipe>> getPendingFavorites() async => List.from(_favs);

  @override
  Future<List<RecipeNote>> getPendingNotes() async =>
      _notes.where((n) => n.syncStatus == 'pending').toList();

  @override
  Future<void> markFavoriteSynced(String recipeId) async {}

  @override
  Future<void> markNoteSynced(String noteId) async {}

  @override
  Future<void> saveSearchCache(
    String cacheKey,
    String query,
    List<Recipe> recipes,
  ) async {
    _searchCache[cacheKey] = List.from(recipes);
  }

  @override
  Future<List<Recipe>> getSearchCache(String cacheKey) async =>
      List.from(_searchCache[cacheKey] ?? const []);

  @override
  Future<List<Recipe>> getLatestSearchCache() async =>
      _searchCache.isNotEmpty ? List.from(_searchCache.values.last) : const [];

  @override
  Future<Recipe?> getTranslatedRecipe(String recipeId) async =>
      _translatedRecipes[recipeId];

  @override
  Future<void> saveTranslatedRecipe(String recipeId, Recipe recipe) async {
    _translatedRecipes[recipeId] = recipe;
  }

  @override
  Future<Map<String, String>> getAllTranslatedTitles() async =>
      Map.from(_translatedTitles);

  @override
  Future<void> saveTranslatedTitle(
    String recipeId,
    String translatedName,
  ) async {
    _translatedTitles[recipeId] = translatedName;
  }
}

/// Fake backend terjemahan untuk pengujian sukses tanpa unduh model ML Kit.
class FakeTranslatorBackend implements TranslatorBackend {
  @override
  Future<bool> areModelsDownloaded() async => true;

  @override
  Future<bool> ensureModelsDownloaded() async => true;

  @override
  Future<String> translate(String text) async => 'ID:$text';

  @override
  Future<void> close() async {}
}

/// Fake backend terjemahan yang selalu gagal (simulasi offline / error).
class FailingTranslatorBackend implements TranslatorBackend {
  final bool modelsAvailable;

  FailingTranslatorBackend({this.modelsAvailable = false});

  @override
  Future<bool> areModelsDownloaded() async => modelsAvailable;

  @override
  Future<bool> ensureModelsDownloaded() async => modelsAvailable;

  @override
  Future<String> translate(String text) async {
    throw Exception('Offline or model error');
  }

  @override
  Future<void> close() async {}
}
