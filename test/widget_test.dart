import 'package:dapur_kos/main.dart';
import 'package:dapur_kos/models/recipe_model.dart';
import 'package:dapur_kos/pages/detail_page.dart';
import 'package:dapur_kos/pages/home_page.dart';
import 'package:dapur_kos/services/meal_api_service.dart';
import 'package:dapur_kos/services/translation_service.dart';
import 'package:dapur_kos/state/auth_provider.dart';
import 'package:dapur_kos/state/recipe_provider.dart';
import 'package:dapur_kos/widgets/recipe_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_services.dart';

RecipeProvider _createTestRecipeProvider() {
  return RecipeProvider(
    apiService: MealApiService(
      client: MockClient((_) async => http.Response('{"meals": []}', 200)),
    ),
    storage: InMemoryLocalStorage(),
    translationService: TranslationService.withBackend(
      FailingTranslatorBackend(modelsAvailable: false),
    ),
    enableConnectivityListener: false,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('1. LoginPage validates empty fields and logs into HomePage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      DapurKosApp(recipeProviderOverride: _createTestRecipeProvider()),
    );
    await tester.pumpAndSettle();

    expect(find.text('DapurKos'), findsOneWidget);
    expect(find.text('Masak Hemat & Praktis Anak Kos'), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'budi@kos.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      'rahasia123',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Mau masak apa hari ini?'), findsOneWidget);
  });

  testWidgets('2. HomePage bottom navigation switches between 4 tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(
            create: (_) => _createTestRecipeProvider(),
          ),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pump();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Jelajah'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Favorit'));
    await tester.pump();
    expect(find.text('Belum Ada Resep Favorit'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump();
    expect(find.text('Profil & Pengaturan'), findsOneWidget);
  });

  testWidgets('3. RecipeCard renders recipe details and handles favorite tap', (
    WidgetTester tester,
  ) async {
    bool tappedFav = false;
    final recipe = Recipe(
      id: '99',
      name: 'Nasi Goreng Kos',
      category: 'Main',
      area: 'Indonesian',
      thumbnail: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeCard(
            recipe: recipe,
            isFavorite: false,
            onTap: () {},
            onFavoriteTap: () => tappedFav = true,
          ),
        ),
      ),
    );

    expect(find.text('Nasi Goreng Kos'), findsOneWidget);
    expect(find.text('Indonesia'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    expect(tappedFav, isTrue);
  });

  testWidgets('4. DetailPage scales portion multiplier and displays steps', (
    WidgetTester tester,
  ) async {
    final recipe = Recipe(
      id: '55',
      name: 'Telur Dadar Hemat',
      category: 'Egg',
      area: 'Indonesian',
      thumbnail: '',
      ingredients: ['2 butir telur', '1/2 sdt garam'],
      instructions: '1. Kocok telur.\n2. Goreng hingga matang.',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(
            create: (_) => _createTestRecipeProvider(),
          ),
        ],
        child: MaterialApp(home: DetailPage(recipe: recipe)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1x Porsi'), findsOneWidget);
    expect(find.text('2 butir telur'), findsOneWidget);
    expect(find.text('Kocok telur.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('2x Porsi'), findsOneWidget);
    expect(find.text('4 butir telur'), findsOneWidget);
  });
}
