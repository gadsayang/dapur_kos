import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';

import '../models/meal_category.dart';
import '../models/recipe_model.dart';
import '../services/firebase_service.dart';
import '../services/local_recipe_service.dart';
import '../services/meal_api_service.dart';
import '../services/translation_service.dart';
import '../storage/local_storage_service.dart';

class RecipeProvider extends ChangeNotifier {
  final MealApiService _apiService;
  final LocalStorageService _storage;
  final LocalRecipeService _localRecipeService;
  final TranslationService _translationService;
  final FirebaseService? _injectedFirebaseService;
  final Connectivity? _connectivity;
  final bool _enableConnectivityListener;

  FirebaseService? _firebaseService;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<List<Recipe>>? _favStreamSub;
  StreamSubscription<List<RecipeNote>>? _notesStreamSub;

  String? _uid;
  bool _initialized = false;

  // Preferences & UI state
  ThemeMode _themeMode = ThemeMode.system;
  bool _compactCardMode = false;
  List<String> _searchHistory = [];

  // Connectivity & Sync state
  bool _isOffline = false;
  bool _isSyncing = false;
  int _pendingSyncCount = 0;
  DateTime? _lastSyncedAt;

  // Home catalog state
  bool _isHomeLoading = false;
  String? _homeError;
  Recipe? _recipeOfTheDay;
  List<MealCategory> _categories = [];
  List<String> _areas = [];
  List<Recipe> _indonesianRecipes = [];
  List<Recipe> _budgetQuickRecipes = [];
  List<Recipe> _popularRecipes = [];
  List<Recipe> _localRecipes = [];

  // Favorites & Notes
  List<Recipe> _favoriteRecipes = [];
  List<RecipeNote> _notes = [];

  // Lazy title & detail memory cache
  final Map<String, String> _translatedTitles = {};
  final Set<String> _attemptedTitleTranslations = {};
  final Map<String, Recipe> _detailCache = {};

  RecipeProvider({
    MealApiService? apiService,
    LocalStorageService? storage,
    LocalRecipeService? localRecipeService,
    TranslationService? translationService,
    FirebaseService? firebaseService,
    this._connectivity,
    this._enableConnectivityListener = true,
  }) : _apiService = apiService ?? MealApiService(),
       _storage = storage ?? LocalStorageService(),
       _localRecipeService = localRecipeService ?? LocalRecipeService(),
       _translationService = translationService ?? TranslationService.instance,
       _injectedFirebaseService = firebaseService;

  // Getters
  MealApiService get apiService => _apiService;
  ThemeMode get themeMode => _themeMode;
  bool get compactCardMode => _compactCardMode;
  List<String> get searchHistory => List.unmodifiable(_searchHistory);

  bool get isOffline => _isOffline;
  bool get isSyncing => _isSyncing;
  int get pendingSyncCount => _pendingSyncCount;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  bool get isHomeLoading => _isHomeLoading;
  String? get homeError => _homeError;
  Recipe? get recipeOfTheDay => _recipeOfTheDay;
  List<MealCategory> get categories => List.unmodifiable(_categories);
  List<String> get areas => List.unmodifiable(_areas);
  List<Recipe> get indonesianRecipes => List.unmodifiable(_indonesianRecipes);
  List<Recipe> get budgetQuickRecipes => List.unmodifiable(_budgetQuickRecipes);
  List<Recipe> get popularRecipes => List.unmodifiable(_popularRecipes);
  List<Recipe> get localRecipes => List.unmodifiable(_localRecipes);

  List<Recipe> get favoriteRecipes => List.unmodifiable(_favoriteRecipes);
  List<RecipeNote> get notes => List.unmodifiable(_notes);
  int get savedNotesCount => _notes.length;

  List<Recipe> get recipes {
    final map = <String, Recipe>{};
    if (_recipeOfTheDay != null) map[_recipeOfTheDay!.id] = _recipeOfTheDay!;
    for (final r in _localRecipes) {
      map[r.id] = r;
    }
    for (final r in _indonesianRecipes) {
      map[r.id] = r;
    }
    for (final r in _budgetQuickRecipes) {
      map[r.id] = r;
    }
    for (final r in _popularRecipes) {
      map[r.id] = r;
    }
    for (final r in _favoriteRecipes) {
      map[r.id] = r;
    }
    return map.values.toList();
  }

  FirebaseService? get _firebase {
    if (_injectedFirebaseService != null) return _injectedFirebaseService;
    if (Firebase.apps.isEmpty) return null;
    return _firebaseService ??= FirebaseService();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      _themeMode = await _storage.getThemeMode();
      _compactCardMode = await _storage.getCompactMode();
      _searchHistory = await _storage.getSearchHistory();
      _favoriteRecipes = await _storage.getFavorites();
      _notes = await _storage.getNotes();
      _pendingSyncCount = await _storage.getPendingSyncCount();
      _localRecipes = await _localRecipeService.loadLocalRecipes();
      final cachedTitles = await _storage.getAllTranslatedTitles();
      _translatedTitles.addAll(cachedTitles);
    } catch (_) {}

    if (_enableConnectivityListener) {
      await _setupConnectivity();
    }
    notifyListeners();
  }

  Future<void> _setupConnectivity() async {
    try {
      final conn = _connectivity ?? Connectivity();
      final results = await conn.checkConnectivity();
      _isOffline = _isResultsOffline(results);
      _connectivitySub = conn.onConnectivityChanged.listen((results) {
        final nowOffline = _isResultsOffline(results);
        if (_isOffline != nowOffline) {
          _isOffline = nowOffline;
          notifyListeners();
          if (!nowOffline) {
            syncPendingData();
          }
        }
      });
    } catch (_) {}
  }

  bool _isResultsOffline(List<ConnectivityResult> results) {
    if (results.isEmpty) return true;
    return results.every((r) => r == ConnectivityResult.none);
  }

  void bindUser(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _favStreamSub?.cancel();
    _notesStreamSub?.cancel();

    final fb = _firebase;
    if (uid == null || fb == null) return;

    _favStreamSub = fb.favoritesStream(uid).listen((remoteFavs) async {
      for (final r in remoteFavs) {
        await _storage.upsertFavorite(r, syncStatus: 'synced');
      }
      _favoriteRecipes = await _storage.getFavorites();
      _pendingSyncCount = await _storage.getPendingSyncCount();
      _lastSyncedAt = DateTime.now();
      notifyListeners();
    }, onError: (_) {});

    _notesStreamSub = fb.notesStream(uid).listen((remoteNotes) async {
      for (final n in remoteNotes) {
        await _storage.upsertNote(n.copyWith(syncStatus: 'synced'));
      }
      _notes = await _storage.getNotes();
      _pendingSyncCount = await _storage.getPendingSyncCount();
      _lastSyncedAt = DateTime.now();
      notifyListeners();
    }, onError: (_) {});

    if (!_isOffline) {
      syncPendingData();
    }
  }

  // ---------------- Theme & Preferences ----------------

  Future<void> setThemeMode(ThemeMode mode) async {
    final normalized = mode == ThemeMode.light ? ThemeMode.system : mode;
    if (_themeMode == normalized) return;
    _themeMode = normalized;
    notifyListeners();
    try {
      await _storage.saveThemeMode(normalized);
    } catch (_) {}
  }

  Future<void> setCompactCardMode(bool value) async {
    if (_compactCardMode == value) return;
    _compactCardMode = value;
    notifyListeners();
    try {
      await _storage.setCompactMode(value);
    } catch (_) {}
  }

  Future<void> addSearchHistory(String query) async {
    if (query.trim().isEmpty) return;
    try {
      _searchHistory = await _storage.addSearchHistory(query);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> removeSearchHistory(String query) async {
    try {
      await _storage.removeSearchHistory(query);
      _searchHistory = await _storage.getSearchHistory();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> clearSearchHistory() async {
    try {
      await _storage.clearSearchHistory();
      _searchHistory = [];
      notifyListeners();
    } catch (_) {}
  }

  // ---------------- Home & Explore API ----------------

  Future<void> loadHomeSections({bool forceRefresh = false}) async {
    if (_isHomeLoading) return;
    if (!forceRefresh &&
        _indonesianRecipes.isNotEmpty &&
        _popularRecipes.isNotEmpty) {
      return;
    }

    _isHomeLoading = true;
    _homeError = null;
    notifyListeners();

    if (_localRecipes.isEmpty) {
      _localRecipes = await _localRecipeService.loadLocalRecipes();
    }

    try {
      final results = await Future.wait([
        _apiService.getRandomMeal(),
        _apiService.getCategories(),
        _apiService.getAreas(),
        _apiService.filterByArea('Indonesian'),
        _apiService.searchMeals('egg'),
        _apiService.filterByCategory('Chicken'),
      ]);

      _recipeOfTheDay = results[0] as Recipe?;
      _categories = results[1] as List<MealCategory>;
      _areas = results[2] as List<String>;
      _indonesianRecipes = results[3] as List<Recipe>;
      _budgetQuickRecipes = results[4] as List<Recipe>;
      _popularRecipes = results[5] as List<Recipe>;

      if (_recipeOfTheDay != null) {
        await _storage.saveSearchCache('home_random', 'random', [
          _recipeOfTheDay!,
        ]);
      }
      await _storage.saveSearchCache(
        'home_indonesian',
        'Indonesian',
        _indonesianRecipes,
      );
      await _storage.saveSearchCache(
        'home_budget',
        'egg',
        _budgetQuickRecipes,
      );
      await _storage.saveSearchCache(
        'home_popular',
        'Chicken',
        _popularRecipes,
      );
    } catch (e) {
      _homeError = e.toString();
      await _loadHomeFromCache();
    } finally {
      _isHomeLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadHomeFromCache() async {
    try {
      final cachedRandom = await _storage.getSearchCache('home_random');
      final cachedIndo = await _storage.getSearchCache('home_indonesian');
      final cachedBudget = await _storage.getSearchCache('home_budget');
      final cachedPopular = await _storage.getSearchCache('home_popular');

      if (_recipeOfTheDay == null && cachedRandom.isNotEmpty) {
        _recipeOfTheDay = cachedRandom.first;
      }
      if (_indonesianRecipes.isEmpty && cachedIndo.isNotEmpty) {
        _indonesianRecipes = cachedIndo;
      }
      if (_budgetQuickRecipes.isEmpty && cachedBudget.isNotEmpty) {
        _budgetQuickRecipes = cachedBudget;
      }
      if (_popularRecipes.isEmpty && cachedPopular.isNotEmpty) {
        _popularRecipes = cachedPopular;
      }
    } catch (_) {}
  }

  List<Recipe> _filterLocalRecipes({
    String query = '',
    String? category,
    String? area,
  }) {
    final cleanQuery = query.trim().toLowerCase();
    return _localRecipes.where((r) {
      if (category != null &&
          category.isNotEmpty &&
          category != 'Semua' &&
          r.category.toLowerCase() != category.toLowerCase()) {
        return false;
      }
      if (area != null &&
          area.isNotEmpty &&
          area != 'Semua' &&
          r.area.toLowerCase() != area.toLowerCase()) {
        return false;
      }
      if (cleanQuery.isEmpty) return true;
      final inName = r.name.toLowerCase().contains(cleanQuery);
      final inCat = r.category.toLowerCase().contains(cleanQuery);
      final inArea = r.area.toLowerCase().contains(cleanQuery);
      final inIngredients = r.ingredients.any(
        (ing) => ing.toLowerCase().contains(cleanQuery),
      );
      return inName || inCat || inArea || inIngredients;
    }).toList();
  }

  Future<List<Recipe>> searchOrFilterRecipes({
    String query = '',
    String? category,
    String? area,
  }) async {
    if (_localRecipes.isEmpty) {
      _localRecipes = await _localRecipeService.loadLocalRecipes();
    }

    final cleanQuery = query.trim();
    final cacheKey = 'explore_${cleanQuery}_${category ?? ''}_${area ?? ''}';
    final localMatches = _filterLocalRecipes(
      query: cleanQuery,
      category: category,
      area: area,
    );

    try {
      final hasCategory =
          category != null && category.isNotEmpty && category != 'Semua';
      final hasArea = area != null && area.isNotEmpty && area != 'Semua';

      List<Recipe> result;
      if (cleanQuery.isNotEmpty) {
        await addSearchHistory(cleanQuery);
        if (hasCategory && category == 'Hemat') {
          result = const [];
        } else {
          result = await _apiService.searchMeals(cleanQuery);
          if (hasCategory) {
            result = result
                .where(
                  (r) => r.category.toLowerCase() == category.toLowerCase(),
                )
                .toList();
          }
          if (hasArea) {
            result = result
                .where((r) => r.area.toLowerCase() == area.toLowerCase())
                .toList();
          }
        }
      } else if (hasCategory && category == 'Hemat') {
        result = const [];
      } else if (hasCategory && hasArea) {
        final pair = await Future.wait([
          _apiService.filterByCategory(category),
          _apiService.filterByArea(area),
        ]);
        final areaIds = pair[1].map((r) => r.id).toSet();
        result = pair[0]
            .where((r) => areaIds.contains(r.id))
            .map((r) => r.copyWith(area: area))
            .toList();
      } else if (hasCategory) {
        result = await _apiService.filterByCategory(category);
      } else if (hasArea) {
        result = await _apiService.filterByArea(area);
      } else {
        result = await _apiService.searchMeals('');
      }

      await _storage.saveSearchCache(cacheKey, cleanQuery, result);
      final existingIds = result.map((r) => r.id).toSet();
      final combined = [
        ...localMatches.where((r) => !existingIds.contains(r.id)),
        ...result,
      ];
      return combined;
    } catch (e) {
      try {
        final cached = await _storage.getSearchCache(cacheKey);
        if (cached.isNotEmpty) {
          final existingIds = cached.map((r) => r.id).toSet();
          return [
            ...localMatches.where((r) => !existingIds.contains(r.id)),
            ...cached,
          ];
        }

        final latest = await _storage.getLatestSearchCache();
        if (latest.isNotEmpty && _isOffline) {
          final existingIds = latest.map((r) => r.id).toSet();
          return [
            ...localMatches.where((r) => !existingIds.contains(r.id)),
            ...latest,
          ];
        }
      } catch (_) {}
      if (localMatches.isNotEmpty) {
        return localMatches;
      }
      rethrow;
    }
  }

  /// Returns the cached Indonesian title for [recipe] if available,
  /// otherwise schedules a lazy ML Kit translation and returns the original title.
  String displayTitleFor(Recipe recipe) {
    if (recipe.isLocalRecipe) return recipe.name;
    final cached = _translatedTitles[recipe.id];
    if (cached != null && cached.isNotEmpty) return cached;

    if (!_attemptedTitleTranslations.contains(recipe.id)) {
      _attemptedTitleTranslations.add(recipe.id);
      _translateTitleLazily(recipe);
    }
    return recipe.name;
  }

  Future<void> _translateTitleLazily(Recipe recipe) async {
    try {
      final cachedRecipe = await _storage.getTranslatedRecipe(recipe.id);
      if (cachedRecipe != null && cachedRecipe.name.trim().isNotEmpty) {
        _translatedTitles[recipe.id] = cachedRecipe.name;
        await _storage.saveTranslatedTitle(recipe.id, cachedRecipe.name);
        notifyListeners();
        return;
      }
    } catch (_) {}

    if (_isOffline) return;

    try {
      final translated = await _translationService.translateText(recipe.name);
      if (translated.trim().isNotEmpty && translated.trim() != recipe.name.trim()) {
        _translatedTitles[recipe.id] = translated;
        try {
          await _storage.saveTranslatedTitle(recipe.id, translated);
        } catch (_) {}
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Translates a non-local recipe using SQLite cache first, then ML Kit.
  Future<TranslationResult> translateRecipeWithCache(Recipe recipe) async {
    if (recipe.isLocalRecipe) {
      return TranslationResult(recipe: recipe, isTranslated: false);
    }

    try {
      final cached = await _storage.getTranslatedRecipe(recipe.id);
      if (cached != null && cached.hasFullDetails) {
        if (cached.name.trim().isNotEmpty) {
          _translatedTitles[recipe.id] = cached.name;
        }
        return TranslationResult(recipe: cached, isTranslated: true);
      }
    } catch (_) {}

    final result = await _translationService.translateRecipe(recipe);
    if (result.isTranslated) {
      _translatedTitles[recipe.id] = result.recipe.name;
      try {
        await _storage.saveTranslatedRecipe(recipe.id, result.recipe);
        await _storage.saveTranslatedTitle(recipe.id, result.recipe.name);
      } catch (_) {}
      notifyListeners();
    }
    return result;
  }

  Future<Recipe> loadRecipeDetail(Recipe recipe) async {
    final existingNote = getNoteForRecipe(recipe.id);
    if (recipe.hasFullDetails) {
      final resolved = existingNote != null
          ? recipe.copyWith(personalNote: existingNote.content)
          : recipe;
      _detailCache[recipe.id] = resolved;
      return resolved;
    }

    final memCached = _detailCache[recipe.id];
    if (memCached != null && memCached.hasFullDetails) {
      return existingNote != null
          ? memCached.copyWith(personalNote: existingNote.content)
          : memCached;
    }

    try {
      final full = await _apiService.lookupMealById(recipe.id);
      if (full != null) {
        final resolved = full.copyWith(
          personalNote: existingNote?.content ?? recipe.personalNote,
          cookTime: recipe.cookTime,
        );
        _detailCache[recipe.id] = resolved;
        return resolved;
      }
    } catch (_) {}
    return recipe;
  }

  Future<Map<String, dynamic>> submitReview({
    required String recipeId,
    required String recipeName,
    required String author,
    required int rating,
    required String comment,
  }) {
    return _apiService.submitReview(
      recipeId: recipeId,
      recipeName: recipeName,
      author: author,
      rating: rating,
      comment: comment,
    );
  }

  // ---------------- Favorites (Offline-First) ----------------

  bool isFavorite(String recipeId) =>
      _favoriteRecipes.any((r) => r.id == recipeId);

  Future<void> toggleFavorite(Recipe recipe) async {
    final currentlyFav = isFavorite(recipe.id);
    if (currentlyFav) {
      _favoriteRecipes =
          _favoriteRecipes.where((r) => r.id != recipe.id).toList();
      notifyListeners();

      await _storage.deleteFavorite(recipe.id);
      final fb = _firebase;
      if (!_isOffline && _uid != null && fb != null) {
        try {
          await fb.deleteFavorite(_uid!, recipe.id);
          _lastSyncedAt = DateTime.now();
        } catch (_) {}
      }
    } else {
      final updated = recipe.copyWith(
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      _favoriteRecipes = [updated, ..._favoriteRecipes];
      notifyListeners();

      await _storage.upsertFavorite(updated, syncStatus: 'pending');
      final fb = _firebase;
      if (!_isOffline && _uid != null && fb != null) {
        try {
          await fb.upsertFavorite(_uid!, updated);
          await _storage.markFavoriteSynced(updated.id);
          _lastSyncedAt = DateTime.now();
        } catch (_) {}
      }
    }
    _pendingSyncCount = await _storage.getPendingSyncCount();
    notifyListeners();
  }

  // ---------------- Notes CRUD (Offline-First) ----------------

  RecipeNote? getNoteForRecipe(String recipeId) {
    final idx = _notes.indexWhere((n) => n.recipeId == recipeId);
    return idx == -1 ? null : _notes[idx];
  }

  Future<void> saveNote({
    String? id,
    required String recipeId,
    required String recipeName,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      if (id != null) await deleteNote(id);
      return;
    }

    final noteId = id ?? 'note_$recipeId';
    final note = RecipeNote(
      id: noteId,
      recipeId: recipeId,
      recipeName: recipeName,
      content: trimmed,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      syncStatus: 'pending',
    );

    final idx = _notes.indexWhere((n) => n.id == noteId);
    if (idx >= 0) {
      _notes[idx] = note;
    } else {
      _notes = [note, ..._notes];
    }
    notifyListeners();

    await _storage.upsertNote(note);
    final fb = _firebase;
    if (!_isOffline && _uid != null && fb != null) {
      try {
        await fb.upsertNote(_uid!, note);
        await _storage.markNoteSynced(note.id);
        final syncedIdx = _notes.indexWhere((n) => n.id == noteId);
        if (syncedIdx >= 0) {
          _notes[syncedIdx] = note.copyWith(syncStatus: 'synced');
        }
        _lastSyncedAt = DateTime.now();
      } catch (_) {}
    }
    _pendingSyncCount = await _storage.getPendingSyncCount();
    notifyListeners();
  }

  Future<void> updatePersonalNote(
    String recipeId,
    String note, {
    String recipeName = 'Resep',
  }) async {
    await saveNote(
      id: 'note_$recipeId',
      recipeId: recipeId,
      recipeName: recipeName,
      content: note,
    );
  }

  Future<void> deleteNote(String noteId) async {
    _notes = _notes.where((n) => n.id != noteId).toList();
    notifyListeners();

    await _storage.deleteNote(noteId);
    final fb = _firebase;
    if (!_isOffline && _uid != null && fb != null) {
      try {
        await fb.deleteNote(_uid!, noteId);
        _lastSyncedAt = DateTime.now();
      } catch (_) {}
    }
    _pendingSyncCount = await _storage.getPendingSyncCount();
    notifyListeners();
  }

  // ---------------- Sync ----------------

  Future<void> syncPendingData() async {
    final fb = _firebase;
    if (_isOffline || _isSyncing || _uid == null || fb == null) return;

    _isSyncing = true;
    notifyListeners();

    try {
      final pendingFavs = await _storage.getPendingFavorites();
      for (final fav in pendingFavs) {
        await fb.upsertFavorite(_uid!, fav);
        await _storage.markFavoriteSynced(fav.id);
      }

      final pendingNotes = await _storage.getPendingNotes();
      for (final note in pendingNotes) {
        await fb.upsertNote(_uid!, note);
        await _storage.markNoteSynced(note.id);
      }

      _favoriteRecipes = await _storage.getFavorites();
      _notes = await _storage.getNotes();
      _pendingSyncCount = await _storage.getPendingSyncCount();
      _lastSyncedAt = DateTime.now();
    } catch (_) {
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _favStreamSub?.cancel();
    _notesStreamSub?.cancel();
    super.dispose();
  }
}
