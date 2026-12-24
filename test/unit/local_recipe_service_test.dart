import 'package:dapur_kos/services/local_recipe_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalRecipeService Tests', () {
    test('loads and parses resep_kos.json into 5 valid local Recipes', () async {
      final service = LocalRecipeService();
      final recipes = await service.loadLocalRecipes();

      expect(recipes, hasLength(5));

      for (var i = 0; i < recipes.length; i++) {
        final recipe = recipes[i];
        expect(recipe.id, startsWith('kos_'));
        expect(recipe.isLocalRecipe, isTrue);
        expect(recipe.category, 'Hemat');
        expect(recipe.area, 'Indonesian');
        expect(
          recipe.thumbnail,
          'assets/images/resep/0${i + 1}.jpg',
        );
        expect(recipe.ingredients.length, inInclusiveRange(4, 6));
        final steps = recipe.instructions
            .split('\n')
            .where((line) => line.trim().isNotEmpty)
            .toList();
        expect(steps.length, inInclusiveRange(4, 6));
      }

      expect(recipes.map((r) => r.cookTime), [
        '15 menit',
        '10 menit',
        '10 menit',
        '15 menit',
        '20 menit',
      ]);

      expect(recipes.map((r) => r.name), [
        'Nasi Goreng Telur',
        'Mi Instan Telur Sayur',
        'Tumis Kangkung',
        'Orak-Arik Tempe',
        'Telur Balado',
      ]);

      final costs = recipes.map((r) => r.estimatedCost).toList();
      expect(costs.every((c) => c != null && c.isNotEmpty), isTrue);
      expect(costs.every((c) => c!.endsWith('/ porsi')), isTrue);
      expect(costs.toSet().length, 5);
    });
  });
}
