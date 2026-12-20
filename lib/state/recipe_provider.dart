import 'package:flutter/material.dart';
import '../models/recipe_model.dart';

class RecipeProvider extends ChangeNotifier {
  final List<Recipe> _recipes = [
    Recipe(
      id: '1',
      name: 'Nasi Goreng Telur Kornet',
      category: 'Menu Utama',
      cookTime: '12 mnt',
      estimatedCost: 'Rp 12.000',
      tags: ['Telur'],
      thumbnail:
          'https://images.unsplash.com/photo-1512058564366-18510be2db19?w=600',
      ingredients: [
        '1 piring nasi putih dingin',
        '1 butir telur ayam',
        '2 sdm kornet sapi',
        '2 siung bawang putih, cincang halus',
        '1 sdm kecap manis dan 1/2 sdt garam',
      ],
      instructions:
          '1. Panaskan sedikit minyak atau margarin, lalu tumis bawang putih hingga harum.\n'
          '2. Masukkan kornet sapi, aduk hingga sedikit kecokelatan dan matang.\n'
          '3. Sisihkan ke pinggir wajan, masukkan telur lalu orak-arik sampai matang.\n'
          '4. Masukkan nasi putih, kecap manis, dan garam, aduk rata di api sedang hingga harum dan sajikan.',
      personalNote: 'Paling enak pakai nasi sisa semalam agar teksturnya pulen.',
    ),
    Recipe(
      id: '2',
      name: 'Tumis Kangkung Bawang Putih',
      category: 'Sayur Cepat',
      cookTime: '8 mnt',
      estimatedCost: 'Rp 6.000',
      tags: ['Sayur'],
      thumbnail:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
      ingredients: [
        '1 ikat kangkung segar, siangi dan cuci bersih',
        '3 siung bawang putih, iris tipis atau geprek',
        '2 butir bawang merah, iris tipis',
        '3 buah cabai rawit, iris serong',
        '1 sdm saus tiram dan sedikit air',
      ],
      instructions:
          '1. Tumis bawang putih, bawang merah, dan cabai rawit hingga harum dan layu.\n'
          '2. Masukkan kangkung lalu tuang sedikit air agar cepat matang merata.\n'
          '3. Tambahkan saus tiram dan sejumput garam, aduk cepat di api besar selama 2 menit.\n'
          '4. Angkat selagi kangkung masih hijau segar dan sajikan hangat.',
    ),
    Recipe(
      id: '3',
      name: 'Orak-Arik Telur Sosis',
      category: 'Lauk Praktis',
      cookTime: '10 mnt',
      estimatedCost: 'Rp 9.000',
      tags: ['Telur'],
      thumbnail:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=600',
      ingredients: [
        '2 butir telur ayam, kocok lepas',
        '2 buah sosis sapi atau ayam, iris tipis serong',
        '2 siung bawang putih, cincang',
        '1 batang daun bawang, iris tipis',
        '1/4 sdt garam, merica bubuk, dan 1 sdm saus sambal',
      ],
      instructions:
          '1. Tumis bawang putih hingga harum, lalu masukkan irisan sosis sampai agak kecokelatan.\n'
          '2. Tuang telur yang sudah dikocok lepas, diamkan sebentar lalu orak-arik perlahan.\n'
          '3. Bumbui dengan garam, merica, dan saus sambal sesuai selera.\n'
          '4. Taburkan daun bawang, aduk sebentar lalu angkat dan sajikan dengan nasi hangat.',
    ),
  ];

  final Set<String> _favoriteIds = {};
  bool _compactCardMode = false;

  List<Recipe> get recipes => List.unmodifiable(_recipes);

  List<Recipe> get favoriteRecipes =>
      _recipes.where((recipe) => _favoriteIds.contains(recipe.id)).toList();

  int get savedNotesCount =>
      _recipes.where((recipe) => recipe.personalNote.trim().isNotEmpty).length;

  bool get compactCardMode => _compactCardMode;

  bool isFavorite(String recipeId) => _favoriteIds.contains(recipeId);

  void toggleFavorite(String recipeId) {
    if (_favoriteIds.contains(recipeId)) {
      _favoriteIds.remove(recipeId);
    } else {
      _favoriteIds.add(recipeId);
    }
    notifyListeners();
  }

  void updatePersonalNote(String recipeId, String note) {
    final index = _recipes.indexWhere((recipe) => recipe.id == recipeId);
    if (index == -1) return;
    _recipes[index].personalNote = note.trim();
    notifyListeners();
  }

  void setCompactCardMode(bool value) {
    if (_compactCardMode == value) return;
    _compactCardMode = value;
    notifyListeners();
  }
}
