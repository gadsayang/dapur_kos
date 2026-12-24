import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/meal_category.dart';
import '../models/recipe_model.dart';

class MealApiException implements Exception {
  final String message;
  final bool isTimeout;
  final int? statusCode;

  const MealApiException(
    this.message, {
    this.isTimeout = false,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class MealApiService {
  static const String baseUrl = 'https://www.themealdb.com/api/json/v1/1';
  static const String reviewPostUrl =
      'https://jsonplaceholder.typicode.com/posts';
  static const Duration requestTimeout = Duration(seconds: 10);

  final http.Client _client;

  MealApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(requestTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MealApiException(
          'Server mengembalikan kode ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const MealApiException('Format respons server tidak valid.');
    } on TimeoutException {
      throw const MealApiException(
        'Koneksi habis waktu (lebih dari 10 detik). Periksa jaringan Anda.',
        isTimeout: true,
      );
    } on SocketException {
      throw const MealApiException(
        'Tidak ada koneksi internet. Menampilkan data luring jika tersedia.',
      );
    } on MealApiException {
      rethrow;
    } catch (e) {
      throw MealApiException('Gagal memuat data resep: $e');
    }
  }

  List<Recipe> _parseMealsList(
    Map<String, dynamic> data, {
    String? fallbackCategory,
    String? fallbackArea,
  }) {
    final meals = data['meals'];
    if (meals is! List) return const [];
    return meals
        .whereType<Map<String, dynamic>>()
        .map((item) {
          final recipe = Recipe.fromJson(
            item,
            fallbackCategory: fallbackCategory,
          );
          if (recipe.area.isEmpty &&
              fallbackArea != null &&
              fallbackArea.isNotEmpty) {
            return recipe.copyWith(area: fallbackArea);
          }
          return recipe;
        })
        .where((r) => r.id.isNotEmpty)
        .toList();
  }

  /// `search.php?s={query}`
  Future<List<Recipe>> searchMeals(String query) async {
    final uri = Uri.parse(
      '$baseUrl/search.php',
    ).replace(queryParameters: {'s': query.trim()});
    final data = await _getJson(uri);
    return _parseMealsList(data);
  }

  /// `lookup.php?i={id}`
  Future<Recipe?> lookupMealById(String id) async {
    final uri = Uri.parse(
      '$baseUrl/lookup.php',
    ).replace(queryParameters: {'i': id.trim()});
    final data = await _getJson(uri);
    final list = _parseMealsList(data);
    return list.isEmpty ? null : list.first;
  }

  /// `filter.php?c={category}`
  Future<List<Recipe>> filterByCategory(String category) async {
    final uri = Uri.parse(
      '$baseUrl/filter.php',
    ).replace(queryParameters: {'c': category.trim()});
    final data = await _getJson(uri);
    return _parseMealsList(data, fallbackCategory: category.trim());
  }

  /// `filter.php?a={area}`
  Future<List<Recipe>> filterByArea(String area) async {
    final uri = Uri.parse(
      '$baseUrl/filter.php',
    ).replace(queryParameters: {'a': area.trim()});
    final data = await _getJson(uri);
    return _parseMealsList(data, fallbackArea: area.trim());
  }

  /// `filter.php?i={ingredient}`
  Future<List<Recipe>> filterByIngredient(String ingredient) async {
    final uri = Uri.parse(
      '$baseUrl/filter.php',
    ).replace(queryParameters: {'i': ingredient.trim()});
    final data = await _getJson(uri);
    return _parseMealsList(data);
  }

  /// `categories.php`
  Future<List<MealCategory>> getCategories() async {
    final uri = Uri.parse('$baseUrl/categories.php');
    final data = await _getJson(uri);
    final raw = data['categories'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(MealCategory.fromJson)
        .where((c) => c.name.isNotEmpty)
        .toList();
  }

  /// `list.php?a=list`
  Future<List<String>> getAreas() async {
    final uri = Uri.parse('$baseUrl/list.php?a=list');
    final data = await _getJson(uri);
    final raw = data['meals'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((e) => (e['strArea'] ?? '').toString().trim())
        .where((area) => area.isNotEmpty && area != 'Unknown')
        .toList();
  }

  /// `random.php`
  Future<Recipe?> getRandomMeal() async {
    final uri = Uri.parse('$baseUrl/random.php');
    final data = await _getJson(uri);
    final list = _parseMealsList(data);
    return list.isEmpty ? null : list.first;
  }

  /// POST ulasan resep ke JSONPlaceholder (`https://jsonplaceholder.typicode.com/posts`)
  Future<Map<String, dynamic>> submitReview({
    required String recipeId,
    required String recipeName,
    required String author,
    required int rating,
    required String comment,
  }) async {
    final uri = Uri.parse(reviewPostUrl);
    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'title': 'Ulasan $recipeName ($rating/5)',
              'body': comment.trim(),
              'userId': 1,
              'recipeId': recipeId,
              'author': author.trim(),
              'rating': rating,
            }),
          )
          .timeout(requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MealApiException(
          'Gagal mengirim ulasan (kode ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'status': 'ok'};
    } on TimeoutException {
      throw const MealApiException(
        'Pengiriman ulasan habis waktu (lebih dari 10 detik).',
        isTimeout: true,
      );
    } on SocketException {
      throw const MealApiException(
        'Tidak dapat mengirim ulasan saat luring.',
      );
    } on MealApiException {
      rethrow;
    } catch (e) {
      throw MealApiException('Gagal mengirim ulasan: $e');
    }
  }
}
