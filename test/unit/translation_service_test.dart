import 'package:dapur_kos/core/id_labels.dart';
import 'package:dapur_kos/models/recipe_model.dart';
import 'package:dapur_kos/services/translation_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTranslatorBackend implements TranslatorBackend {
  @override
  Future<bool> areModelsDownloaded() async => true;

  @override
  Future<bool> ensureModelsDownloaded() async => true;

  @override
  Future<String> translate(String text) async => 'ID:$text';

  @override
  Future<void> close() async {}
}

class _FailingTranslatorBackend implements TranslatorBackend {
  final bool modelsAvailable;

  _FailingTranslatorBackend({this.modelsAvailable = false});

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

void main() {
  group('TranslationService Tests', () {
    test('returns original text when translation fails or offline', () async {
      final service = TranslationService.withBackend(
        _FailingTranslatorBackend(modelsAvailable: true),
      );

      const originalText = '2 tbsp chopped onion and 1 clove garlic';
      final translated = await service.translateText(
        originalText,
        applyUnits: true,
      );
      expect(translated, originalText);

      final offlineService = TranslationService.withBackend(
        _FailingTranslatorBackend(modelsAvailable: false),
      );
      final recipe = Recipe(
        id: '52772',
        name: 'Teriyaki Chicken',
        category: 'Chicken',
        area: 'Japanese',
        instructions: 'Cook chicken.\nAdd sauce.',
        thumbnail: 'https://example.com/img.jpg',
        ingredients: ['2 tbsp Soy Sauce', '1 tsp Sugar'],
      );

      final result = await offlineService.translateRecipe(recipe);
      expect(result.isTranslated, isFalse);
      expect(result.message, 'Terjemahan belum tersedia, menampilkan teks asli');
      expect(result.recipe.instructions, recipe.instructions);
      expect(result.recipe.ingredients, recipe.ingredients);
      expect(result.recipe.category, recipe.category);

      final failingTranslateResult = await service.translateRecipe(recipe);
      expect(failingTranslateResult.isTranslated, isFalse);
      expect(
        failingTranslateResult.message,
        'Terjemahan belum tersedia, menampilkan teks asli',
      );
    });

    test('translates recipe name, ingredients, and uses IdLabels for category/area', () async {
      final service = TranslationService.withBackend(_FakeTranslatorBackend());
      final recipe = Recipe(
        id: '52772',
        name: 'Teriyaki Chicken',
        category: 'Chicken',
        area: 'Japanese',
        instructions: 'Cook chicken.',
        thumbnail: 'https://example.com/img.jpg',
        ingredients: ['2 tbsp Soy Sauce'],
      );

      final result = await service.translateRecipe(recipe);
      expect(result.isTranslated, isTrue);
      expect(result.recipe.name, 'ID:Teriyaki Chicken');
      expect(result.recipe.category, 'Ayam');
      expect(result.recipe.area, 'Jepang');
    });

    test('IdLabels translates known categories/areas and keeps unknown values', () {
      expect(IdLabels.category('Beef'), 'Daging Sapi');
      expect(IdLabels.category('Seafood'), 'Makanan Laut');
      expect(IdLabels.category('CustomCat'), 'CustomCat');
      expect(IdLabels.area('French'), 'Prancis');
      expect(IdLabels.area('Indonesian'), 'Indonesia');
      expect(IdLabels.area('Mars'), 'Mars');
    });
  });
}
