import 'package:dapur_kos/models/recipe_model.dart';
import 'package:dapur_kos/services/meal_api_service.dart';
import 'package:dapur_kos/state/recipe_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_services.dart';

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
        storage: InMemoryLocalStorage(),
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
