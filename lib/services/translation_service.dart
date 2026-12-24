import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../core/id_labels.dart';
import '../models/recipe_model.dart';

/// Abstraction over ML Kit translation for testability with fakes.
abstract class TranslatorBackend {
  Future<bool> areModelsDownloaded() async => false;
  Future<bool> ensureModelsDownloaded();
  Future<String> translate(String text);
  Future<void> close();
}

class _MlKitTranslatorBackend implements TranslatorBackend {
  final OnDeviceTranslatorModelManager _modelManager =
      OnDeviceTranslatorModelManager();
  OnDeviceTranslator? _translator;

  OnDeviceTranslator get _activeTranslator => _translator ??= OnDeviceTranslator(
        sourceLanguage: TranslateLanguage.english,
        targetLanguage: TranslateLanguage.indonesian,
      );

  @override
  Future<bool> areModelsDownloaded() async {
    try {
      final hasEn = await _modelManager.isModelDownloaded(
        TranslateLanguage.english.bcpCode,
      );
      final hasId = await _modelManager.isModelDownloaded(
        TranslateLanguage.indonesian.bcpCode,
      );
      return hasEn && hasId;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> ensureModelsDownloaded() async {
    try {
      final enCode = TranslateLanguage.english.bcpCode;
      final idCode = TranslateLanguage.indonesian.bcpCode;

      final hasEn = await _modelManager.isModelDownloaded(enCode);
      if (!hasEn) {
        final ok = await _modelManager
            .downloadModel(enCode, isWifiRequired: false)
            .timeout(const Duration(seconds: 45), onTimeout: () => false);
        if (!ok) return false;
      }

      final hasId = await _modelManager.isModelDownloaded(idCode);
      if (!hasId) {
        final ok = await _modelManager
            .downloadModel(idCode, isWifiRequired: false)
            .timeout(const Duration(seconds: 45), onTimeout: () => false);
        if (!ok) return false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> translate(String text) {
    return _activeTranslator.translateText(text);
  }

  @override
  Future<void> close() async {
    await _translator?.close();
    _translator = null;
  }
}

class TranslationResult {
  final Recipe recipe;
  final bool isTranslated;
  final String? message;

  const TranslationResult({
    required this.recipe,
    required this.isTranslated,
    this.message,
  });
}

class TranslationService {
  static final TranslationService instance = TranslationService._internal();

  factory TranslationService() => instance;

  TranslationService._internal() : _backend = _MlKitTranslatorBackend();

  @visibleForTesting
  TranslationService.withBackend(this._backend);

  final TranslatorBackend _backend;
  final Map<String, String> _memoryCache = {};
  final ValueNotifier<bool> isDownloadingModels = ValueNotifier<bool>(false);
  Future<bool>? _modelDownloadFuture;

  static final List<MapEntry<RegExp, String>> _unitDictionary = [
    MapEntry(
      RegExp(r'\b(tablespoons?|tbsp\.?|tbs\.?)\b', caseSensitive: false),
      'sdm',
    ),
    MapEntry(
      RegExp(r'\b(teaspoons?|tsp\.?)\b', caseSensitive: false),
      'sdt',
    ),
    MapEntry(RegExp(r'\bcups?\b', caseSensitive: false), 'cangkir'),
    MapEntry(RegExp(r'\bpinch(?:es)?\b', caseSensitive: false), 'sejumput'),
    MapEntry(RegExp(r'\bcloves?\b', caseSensitive: false), 'siung'),
    MapEntry(
      RegExp(r'\b(pounds?|lbs?\.?)\b', caseSensitive: false),
      'pon',
    ),
    MapEntry(RegExp(r'\bto taste\b', caseSensitive: false), 'secukupnya'),
    MapEntry(RegExp(r'\bchopped\b', caseSensitive: false), 'cincang'),
    MapEntry(RegExp(r'\bsliced\b', caseSensitive: false), 'iris'),
    MapEntry(RegExp(r'\blarge\b', caseSensitive: false), 'besar'),
    MapEntry(RegExp(r'\bmedium\b', caseSensitive: false), 'sedang'),
    MapEntry(RegExp(r'\bsmall\b', caseSensitive: false), 'kecil'),
  ];

  /// Replaces English cooking units and modifiers with Indonesian equivalents.
  String applyUnitDictionary(String text) {
    var result = text;
    for (final entry in _unitDictionary) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  Future<bool> ensureModelsReady() async {
    if (_modelDownloadFuture != null) {
      final ok = await _modelDownloadFuture!;
      if (!ok) _modelDownloadFuture = null;
      return ok;
    }

    final future = () async {
      final alreadyDownloaded = await _backend.areModelsDownloaded();
      if (!alreadyDownloaded) {
        isDownloadingModels.value = true;
      }
      try {
        return await _backend.ensureModelsDownloaded();
      } catch (_) {
        return false;
      } finally {
        isDownloadingModels.value = false;
      }
    }();

    _modelDownloadFuture = future;
    final ok = await future;
    if (!ok) _modelDownloadFuture = null;
    return ok;
  }

  Future<String> _translateStrict(
    String text, {
    bool applyUnits = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;

    final cacheKey = '${applyUnits ? 'u:' : 't:'}$trimmed';
    final cached = _memoryCache[cacheKey];
    if (cached != null) return cached;

    final translated = await _backend.translate(trimmed);
    final normalized =
        applyUnits ? applyUnitDictionary(translated) : translated.trim();
    final finalText = normalized.isEmpty ? text : normalized;
    _memoryCache[cacheKey] = finalText;
    return finalText;
  }

  /// Translates [text] from English to Indonesian with in-memory caching.
  /// Returns the original [text] if translation fails.
  Future<String> translateText(
    String text, {
    bool applyUnits = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;

    try {
      final ready = await ensureModelsReady();
      if (!ready) return text;
      return await _translateStrict(trimmed, applyUnits: applyUnits);
    } catch (_) {
      return text;
    }
  }

  /// Translates recipe name, ingredients, and line-by-line instructions.
  /// Category and area use the static Indonesian dictionary ([IdLabels]).
  /// Local Indonesian recipes (`kos_*`) are returned untouched.
  Future<TranslationResult> translateRecipe(Recipe recipe) async {
    if (recipe.isLocalRecipe) {
      return TranslationResult(recipe: recipe, isTranslated: false);
    }

    final modelsReady = await ensureModelsReady();
    if (!modelsReady) {
      return TranslationResult(
        recipe: recipe,
        isTranslated: false,
        message: 'Terjemahan belum tersedia, menampilkan teks asli',
      );
    }

    try {
      final translatedName = recipe.name.isNotEmpty
          ? await _translateStrict(recipe.name)
          : recipe.name;

      final translatedCategory = IdLabels.category(recipe.category);
      final translatedArea = IdLabels.area(recipe.area);

      final translatedIngredients = <String>[];
      for (final ingredient in recipe.ingredients) {
        final translated = await _translateStrict(ingredient, applyUnits: true);
        translatedIngredients.add(translated);
      }

      final rawLines = recipe.instructions.split(RegExp(r'\r?\n'));
      final translatedLines = <String>[];
      for (final line in rawLines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        translatedLines.add(await _translateStrict(trimmed));
      }

      final translatedRecipe = recipe.copyWith(
        name: translatedName,
        category: translatedCategory,
        area: translatedArea,
        ingredients: translatedIngredients,
        instructions: translatedLines.join('\n'),
      );

      return TranslationResult(
        recipe: translatedRecipe,
        isTranslated: true,
      );
    } catch (_) {
      return TranslationResult(
        recipe: recipe,
        isTranslated: false,
        message: 'Terjemahan belum tersedia, menampilkan teks asli',
      );
    }
  }

  @visibleForTesting
  void clearCache() {
    _memoryCache.clear();
    _modelDownloadFuture = null;
  }

  Future<void> dispose() => _backend.close();
}
