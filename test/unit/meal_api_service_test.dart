import 'dart:convert';

import 'package:dapur_kos/services/meal_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('MealApiService Unit Tests', () {
    test('searchMeals parses list of recipes from TheMealDB', () async {
      final client = MockClient((request) async {
        expect(request.url.path, contains('search.php'));
        expect(request.url.queryParameters['s'], 'egg');
        return http.Response(
          jsonEncode({
            'meals': [
              {
                'idMeal': '1',
                'strMeal': 'Egg Fried Rice',
                'strCategory': 'Side',
                'strArea': 'Chinese',
                'strMealThumb': 'https://example.com/1.jpg',
                'strInstructions': 'Fry rice with egg.',
                'strIngredient1': 'Egg',
                'strMeasure1': '2',
              },
            ],
          }),
          200,
        );
      });

      final service = MealApiService(client: client);
      final results = await service.searchMeals('egg');

      expect(results, hasLength(1));
      expect(results.first.name, 'Egg Fried Rice');
      expect(results.first.ingredients, ['2 Egg']);
    });

    test('getCategories parses MealCategory list', () async {
      final client = MockClient((request) async {
        expect(request.url.path, contains('categories.php'));
        return http.Response(
          jsonEncode({
            'categories': [
              {
                'idCategory': '1',
                'strCategory': 'Chicken',
                'strCategoryThumb': 'https://example.com/chicken.png',
                'strCategoryDescription': 'Chicken dishes',
              },
            ],
          }),
          200,
        );
      });

      final service = MealApiService(client: client);
      final categories = await service.getCategories();

      expect(categories, hasLength(1));
      expect(categories.first.name, 'Chicken');
    });

    test('getAreas parses area names and filters Unknown', () async {
      final client = MockClient((request) async {
        expect(request.url.path, contains('list.php'));
        return http.Response(
          jsonEncode({
            'meals': [
              {'strArea': 'Indonesian'},
              {'strArea': 'Unknown'},
              {'strArea': 'Japanese'},
            ],
          }),
          200,
        );
      });

      final service = MealApiService(client: client);
      final areas = await service.getAreas();

      expect(areas, ['Indonesian', 'Japanese']);
    });

    test('submitReview sends POST request to JSONPlaceholder', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://jsonplaceholder.typicode.com/posts',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['rating'], 5);
        expect(body['recipeId'], '52772');
        return http.Response(jsonEncode({'id': 101, ...body}), 201);
      });

      final service = MealApiService(client: client);
      final response = await service.submitReview(
        recipeId: '52772',
        recipeName: 'Teriyaki Chicken',
        author: 'Budi',
        rating: 5,
        comment: 'Enak dan hemat!',
      );

      expect(response['id'], 101);
    });

    test('throws MealApiException on non-200 HTTP status', () async {
      final client = MockClient((_) async => http.Response('Error', 500));
      final service = MealApiService(client: client);

      expect(
        () => service.getRandomMeal(),
        throwsA(
          isA<MealApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });
  });
}
