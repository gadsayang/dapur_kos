import 'dart:convert';

class Recipe {
  final String id;
  final String name;
  final String category;
  final String area;
  final String instructions;
  final String thumbnail;
  final String youtubeUrl;
  final List<String> ingredients;
  String personalNote;
  final int updatedAt;
  final String? cookTime;
  final String? estimatedCost;
  final List<String> tags;

  Recipe({
    required this.id,
    required this.name,
    required this.category,
    this.area = '',
    this.instructions = '',
    required this.thumbnail,
    this.youtubeUrl = '',
    this.ingredients = const [],
    this.personalNote = '',
    int? updatedAt,
    this.cookTime,
    this.estimatedCost,
    this.tags = const [],
  }) : updatedAt = updatedAt ?? DateTime.now().millisecondsSinceEpoch;

  bool get hasFullDetails =>
      instructions.trim().isNotEmpty && ingredients.isNotEmpty;

  bool get isLocalRecipe => id.startsWith('kos_');

  bool get hasCookTime => cookTime != null && cookTime!.trim().isNotEmpty;

  bool get hasEstimatedCost =>
      isLocalRecipe &&
      estimatedCost != null &&
      estimatedCost!.trim().isNotEmpty;

  static String formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  Recipe copyWith({
    String? id,
    String? name,
    String? category,
    String? area,
    String? instructions,
    String? thumbnail,
    String? youtubeUrl,
    List<String>? ingredients,
    String? personalNote,
    int? updatedAt,
    String? cookTime,
    String? estimatedCost,
    List<String>? tags,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      area: area ?? this.area,
      instructions: instructions ?? this.instructions,
      thumbnail: thumbnail ?? this.thumbnail,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      ingredients: ingredients ?? List<String>.from(this.ingredients),
      personalNote: personalNote ?? this.personalNote,
      updatedAt: updatedAt ?? this.updatedAt,
      cookTime: cookTime ?? this.cookTime,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      tags: tags ?? List<String>.from(this.tags),
    );
  }

  /// Parses JSON from TheMealDB API, Firestore, or standard JSON.
  /// Loops 1..20 to combine non-empty `strIngredient1..20` and `strMeasure1..20`.
  factory Recipe.fromJson(
    Map<String, dynamic> json, {
    String? fallbackCategory,
  }) {
    final List<String> parsedIngredients = [];

    for (int i = 1; i <= 20; i++) {
      final rawIngredient = (json['strIngredient$i'] ?? '').toString().trim();
      final rawMeasure = (json['strMeasure$i'] ?? '').toString().trim();

      if (rawIngredient.isNotEmpty) {
        final combined = rawMeasure.isNotEmpty
            ? '$rawMeasure $rawIngredient'
            : rawIngredient;
        parsedIngredients.add(combined);
      }
    }

    int totalHarga = 0;
    bool hasAnyHarga = false;

    // Fallback if deserializing from Firestore/local JSON containing `ingredients` list.
    if (parsedIngredients.isEmpty && json['ingredients'] is List) {
      for (final item in json['ingredients'] as List) {
        if (item is Map) {
          final name = (item['name'] ?? '').toString().trim();
          final measure = (item['measure'] ?? '').toString().trim();
          if (name.isNotEmpty) {
            parsedIngredients.add(measure.isNotEmpty ? '$measure $name' : name);
          }
          if (item.containsKey('harga') && item['harga'] != null) {
            final rawHarga = item['harga'];
            final int? parsedHarga = rawHarga is int
                ? rawHarga
                : int.tryParse(rawHarga.toString().trim());
            if (parsedHarga != null && parsedHarga >= 0) {
              hasAnyHarga = true;
              totalHarga += parsedHarga;
            }
          }
        } else {
          final text = item.toString().trim();
          if (text.isNotEmpty) {
            parsedIngredients.add(text);
          }
        }
      }
    }

    // Parse tags from comma-separated string (TheMealDB) or List (JSON/Firestore).
    List<String> parsedTags = [];
    final rawTags = json['strTags'] ?? json['tags'];
    if (rawTags is String && rawTags.trim().isNotEmpty) {
      parsedTags = rawTags
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawTags is List) {
      parsedTags = rawTags
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final rawCategory =
        (json['strCategory'] ?? json['category'] ?? fallbackCategory ?? 'Umum')
            .toString()
            .trim();

    final rawUpdatedAt = json['updatedAt'];
    int? resolvedUpdatedAt;
    if (rawUpdatedAt is int) {
      resolvedUpdatedAt = rawUpdatedAt;
    } else if (rawUpdatedAt is String) {
      resolvedUpdatedAt = int.tryParse(rawUpdatedAt);
    }

    String? resolvedCookTime;
    final rawWaktu = json['waktuMenit'];
    int? waktuMenit;
    if (rawWaktu is int) {
      waktuMenit = rawWaktu;
    } else if (rawWaktu is String) {
      waktuMenit = int.tryParse(rawWaktu.trim());
    }
    if (waktuMenit != null && waktuMenit > 0) {
      resolvedCookTime = '$waktuMenit menit';
    } else {
      final rawCookTime = json['cookTime']?.toString().trim();
      if (rawCookTime != null && rawCookTime.isNotEmpty) {
        resolvedCookTime = rawCookTime;
      }
    }

    final rawId = (json['idMeal'] ?? json['id'] ?? '').toString();
    String? resolvedEstimatedCost;
    if (rawId.startsWith('kos_')) {
      if (hasAnyHarga && totalHarga > 0) {
        resolvedEstimatedCost = 'Rp ${formatRupiah(totalHarga)} / porsi';
      } else {
        final rawEstimatedCost = json['estimatedCost']?.toString().trim();
        if (rawEstimatedCost != null && rawEstimatedCost.isNotEmpty) {
          resolvedEstimatedCost = rawEstimatedCost;
        }
      }
    }

    return Recipe(
      id: rawId,
      name: (json['strMeal'] ?? json['name'] ?? 'Resep Tanpa Nama').toString(),
      category: rawCategory.isEmpty ? 'Umum' : rawCategory,
      area: (json['strArea'] ?? json['area'] ?? '').toString().trim(),
      instructions: (json['strInstructions'] ?? json['instructions'] ?? '')
          .toString(),
      thumbnail: (json['strMealThumb'] ?? json['thumbnail'] ?? '')
          .toString()
          .trim(),
      youtubeUrl: (json['strYoutube'] ?? json['youtubeUrl'] ?? '')
          .toString()
          .trim(),
      ingredients: parsedIngredients,
      personalNote: (json['personalNote'] ?? '').toString(),
      updatedAt: resolvedUpdatedAt,
      cookTime: resolvedCookTime,
      estimatedCost: resolvedEstimatedCost,
      tags: parsedTags,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'area': area,
      'instructions': instructions,
      'thumbnail': thumbnail,
      'youtubeUrl': youtubeUrl,
      'ingredients': ingredients,
      'personalNote': personalNote,
      'updatedAt': updatedAt,
      if (hasCookTime) 'cookTime': cookTime,
      if (isLocalRecipe && estimatedCost != null) 'estimatedCost': estimatedCost,
      'tags': tags,
    };
  }

  /// Serializes into a flat Map for SQLite storage.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'area': area,
      'instructions': instructions,
      'thumbnail': thumbnail,
      'youtube_url': youtubeUrl,
      'ingredients': jsonEncode(ingredients),
      'personal_note': personalNote,
      'updated_at': updatedAt,
      'cook_time': cookTime,
      'estimated_cost': isLocalRecipe ? estimatedCost : null,
    };
  }

  /// Deserializes a SQLite row into a [Recipe].
  factory Recipe.fromMap(Map<String, dynamic> map) {
    List<String> decodedIngredients = [];
    final rawIngredients = map['ingredients'];
    if (rawIngredients is String && rawIngredients.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawIngredients);
        if (decoded is List) {
          decodedIngredients = decoded
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }
      } catch (_) {
        decodedIngredients = [];
      }
    }

    final rawId = (map['id'] ?? '').toString();
    final rawCookTime = map['cook_time']?.toString().trim();
    final rawEstimatedCost = map['estimated_cost']?.toString().trim();

    return Recipe(
      id: rawId,
      name: (map['name'] ?? '').toString(),
      category: (map['category'] ?? 'Umum').toString(),
      area: (map['area'] ?? '').toString(),
      instructions: (map['instructions'] ?? '').toString(),
      thumbnail: (map['thumbnail'] ?? '').toString(),
      youtubeUrl: (map['youtube_url'] ?? '').toString(),
      ingredients: decodedIngredients,
      personalNote: (map['personal_note'] ?? '').toString(),
      updatedAt: map['updated_at'] is int
          ? map['updated_at'] as int
          : int.tryParse((map['updated_at'] ?? '').toString()),
      cookTime:
          (rawCookTime != null && rawCookTime.isNotEmpty) ? rawCookTime : null,
      estimatedCost: (rawId.startsWith('kos_') &&
              rawEstimatedCost != null &&
              rawEstimatedCost.isNotEmpty)
          ? rawEstimatedCost
          : null,
    );
  }
}
