import 'package:dapur_kos/models/recipe_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Recipe Model Tests', () {
    test('fromJson parses TheMealDB ingredients and measures 1..20', () {
      final json = {
        'idMeal': '52772',
        'strMeal': 'Teriyaki Chicken',
        'strCategory': 'Chicken',
        'strArea': 'Japanese',
        'strInstructions': '1. Cook chicken.\n2. Add sauce.',
        'strMealThumb': 'https://example.com/img.jpg',
        'strTags': 'Meat,Quick',
        'strIngredient1': 'Chicken',
        'strMeasure1': '500g',
        'strIngredient2': 'Soy Sauce',
        'strMeasure2': '2 tbsp',
        'strIngredient3': '',
        'strMeasure3': '',
      };

      final recipe = Recipe.fromJson(json);

      expect(recipe.id, '52772');
      expect(recipe.name, 'Teriyaki Chicken');
      expect(recipe.category, 'Chicken');
      expect(recipe.area, 'Japanese');
      expect(recipe.ingredients, ['500g Chicken', '2 tbsp Soy Sauce']);
      expect(recipe.tags, ['Meat', 'Quick']);
      expect(recipe.cookTime, isNull);
      expect(recipe.estimatedCost, isNull);
      expect(recipe.hasFullDetails, isTrue);
    });

    test('local recipe computes estimatedCost from ingredient harga and waktuMenit', () {
      final json = {
        'id': 'kos_99',
        'name': 'Telur Ceplok',
        'category': 'Hemat',
        'area': 'Indonesian',
        'waktuMenit': 7,
        'thumbnail': 'assets/images/resep/01.jpg',
        'instructions': 'Goreng telur.',
        'ingredients': [
          {'name': 'telur', 'measure': '1 butir', 'harga': 2500},
          {'name': 'minyak', 'measure': '1 sdm', 'harga': 500},
        ],
      };

      final recipe = Recipe.fromJson(json);
      expect(recipe.cookTime, '7 menit');
      expect(recipe.estimatedCost, 'Rp 3.000 / porsi');

      final noPriceJson = {
        'id': 'kos_98',
        'name': 'Tanpa Harga',
        'category': 'Hemat',
        'ingredients': [
          {'name': 'air', 'measure': '1 gelas'},
        ],
      };
      expect(Recipe.fromJson(noPriceJson).estimatedCost, isNull);
    });

    test('toJson and fromJson roundtrip preserves fields', () {
      final original = Recipe(
        id: '101',
        name: 'Nasi Goreng Kos',
        category: 'Indonesian',
        area: 'Indonesian',
        instructions: 'Goreng nasi dengan bumbu.',
        thumbnail: 'https://example.com/nasgor.jpg',
        ingredients: ['1 piring nasi', '1 butir telur'],
        personalNote: 'Tambah cabai rawit',
        updatedAt: 1700000000000,
      );

      final restored = Recipe.fromJson(original.toJson());

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.category, original.category);
      expect(restored.area, original.area);
      expect(restored.ingredients, original.ingredients);
      expect(restored.personalNote, original.personalNote);
      expect(restored.updatedAt, original.updatedAt);
    });

    test('toMap and fromMap SQLite roundtrip preserves fields', () {
      final original = Recipe(
        id: '202',
        name: 'Telur Dadar',
        category: 'Egg',
        area: 'Indonesian',
        instructions: 'Kocok dan goreng.',
        thumbnail: 'https://example.com/telur.jpg',
        ingredients: ['2 butir telur', '1/4 sdt garam'],
        personalNote: 'Pakai daun bawang',
        updatedAt: 1700000001000,
      );

      final restored = Recipe.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.ingredients, original.ingredients);
      expect(restored.personalNote, original.personalNote);
      expect(restored.updatedAt, original.updatedAt);
    });

    test('copyWith updates only specified fields', () {
      final original = Recipe(
        id: '303',
        name: 'Mie Rebus',
        category: 'Pasta',
        thumbnail: 'https://example.com/mie.jpg',
      );

      final updated = original.copyWith(
        area: 'Indonesian',
        personalNote: 'Tambah sawi',
      );

      expect(updated.id, '303');
      expect(updated.name, 'Mie Rebus');
      expect(updated.area, 'Indonesian');
      expect(updated.personalNote, 'Tambah sawi');
    });

    test('fromJson uses default category Umum and trims strTags items', () {
      final json = {
        'idMeal': '404',
        'strMeal': 'Tahu Goreng',
        'strTags': ' Goreng , , Cepat , ',
      };

      final recipe = Recipe.fromJson(json);

      expect(recipe.category, 'Umum');
      expect(recipe.tags, ['Goreng', 'Cepat']);
    });
  });
}
