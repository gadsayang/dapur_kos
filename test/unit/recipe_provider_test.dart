import 'package:dapur_kos/models/recipe_model.dart';
import 'package:dapur_kos/services/meal_api_service.dart';
import 'package:dapur_kos/state/recipe_provider.dart';
import 'package:dapur_kos/storage/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryLocalStorage extends LocalStorageService {
  ThemeMode _theme = ThemeMode.system;
  bool _compact = false;
  List<String> _history = [];
  final List<Recipe> _favs = [];
  final List<RecipeNote> _notes = [];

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
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RecipeProvider Unit Tests', () {
    RecipeProvider createProvider() {
      final api = MealApiService(
        client: MockClient((_) async => http.Response('{"meals": []}', 200)),
      );
      return RecipeProvider(
        apiService: api,
        storage: _InMemoryLocalStorage(),
        enableConnectivityListener: false,
      );
    }

    test('setThemeMode updates and persists theme mode', () async {
      final provider = createProvider();
      await provider.initialize();

      expect(provider.themeMode, ThemeMode.system);
      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.themeMode, ThemeMode.dark);
    });

    test('searchHistory adds, deduplicates, and clears items', () async {
      final provider = createProvider();
      await provider.initialize();

      await provider.addSearchHistory('Ayam');
      await provider.addSearchHistory('Telur');
      await provider.addSearchHistory('Ayam');

      expect(provider.searchHistory, ['Ayam', 'Telur']);

      await provider.clearSearchHistory();
      expect(provider.searchHistory, isEmpty);
    });

    test('toggleFavorite adds and removes recipe from favorites', () async {
      final provider = createProvider();
      await provider.initialize();

      final recipe = Recipe(
        id: '10',
        name: 'Soto Ayam',
        category: 'Chicken',
        thumbnail: 'https://example.com/soto.jpg',
      );

      await provider.toggleFavorite(recipe);
      expect(provider.isFavorite('10'), isTrue);
      expect(provider.favoriteRecipes, hasLength(1));

      await provider.toggleFavorite(recipe);
      expect(provider.isFavorite('10'), isFalse);
      expect(provider.favoriteRecipes, isEmpty);
    });

    test('saveNote and deleteNote manage notes CRUD', () async {
      final provider = createProvider();
      await provider.initialize();

      await provider.saveNote(
        id: 'note_10',
        recipeId: '10',
        recipeName: 'Soto Ayam',
        content: 'Tambah perasan jeruk nipis',
      );

      expect(provider.notes, hasLength(1));
      expect(
        provider.getNoteForRecipe('10')?.content,
        'Tambah perasan jeruk nipis',
      );

      await provider.deleteNote('note_10');
      expect(provider.notes, isEmpty);
    });
  });
}
