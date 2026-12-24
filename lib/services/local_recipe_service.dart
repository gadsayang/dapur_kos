import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/recipe_model.dart';

class LocalRecipeService {
  static const String assetPath = 'assets/data/resep_kos.json';

  final AssetBundle _bundle;
  List<Recipe>? _cachedRecipes;

  LocalRecipeService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// Parses raw JSON string from `resep_kos.json` into a list of [Recipe].
  static List<Recipe> parseRecipes(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((item) => Recipe.fromJson(item, fallbackCategory: 'Hemat'))
        .toList();
  }

  /// Loads the 5 local Indonesian student recipes from assets.
  Future<List<Recipe>> loadLocalRecipes({bool forceReload = false}) async {
    if (!forceReload && _cachedRecipes != null) {
      return _cachedRecipes!;
    }
    try {
      final rawJson = await _bundle.loadString(assetPath);
      _cachedRecipes = parseRecipes(rawJson);
      return _cachedRecipes!;
    } catch (_) {
      return [];
    }
  }
}
