import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/id_labels.dart';
import '../models/recipe_model.dart';
import '../services/firebase_service.dart';
import '../state/auth_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_card.dart';
import '../widgets/state_placeholder.dart';
import 'detail_page.dart';

class FavoritePage extends StatefulWidget {
  final VoidCallback? onExploreTap;

  const FavoritePage({super.key, this.onExploreTap});

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> _filter(List<Recipe> items, RecipeProvider recipeProvider) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((r) {
      final translatedTitle = recipeProvider.displayTitleFor(r).toLowerCase();
      final categoryId = IdLabels.category(r.category).toLowerCase();
      final areaId = IdLabels.area(r.area).toLowerCase();
      return r.name.toLowerCase().contains(q) ||
          translatedTitle.contains(q) ||
          r.category.toLowerCase().contains(q) ||
          categoryId.contains(q) ||
          r.area.toLowerCase().contains(q) ||
          areaId.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final recipeProvider = context.watch<RecipeProvider>();
    final canUseStream =
        Firebase.apps.isNotEmpty && auth.uid != null && !recipeProvider.isOffline;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Koleksi Saya',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Resep Favorit',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              if (recipeProvider.favoriteRecipes.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLightOf(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${recipeProvider.favoriteRecipes.length} tersimpan',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari di favorit...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.textSecondaryOf(context),
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: canUseStream
                ? StreamBuilder<List<Recipe>>(
                    stream: FirebaseService().favoritesStream(auth.uid!),
                    initialData: recipeProvider.favoriteRecipes,
                    builder: (context, snapshot) {
                      final items =
                          snapshot.data ?? recipeProvider.favoriteRecipes;
                      return _buildList(
                        context,
                        _filter(items, recipeProvider),
                        recipeProvider,
                      );
                    },
                  )
                : _buildList(
                    context,
                    _filter(recipeProvider.favoriteRecipes, recipeProvider),
                    recipeProvider,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<Recipe> favorites,
    RecipeProvider recipeProvider,
  ) {
    if (favorites.isEmpty) {
      return SingleChildScrollView(
        child: StatePlaceholder(
          icon: Icons.favorite_border_rounded,
          title: _query.isNotEmpty
              ? 'Favorit Tidak Ditemukan'
              : 'Belum Ada Resep Favorit',
          message: _query.isNotEmpty
              ? 'Tidak ada resep favorit yang cocok dengan "$_query".'
              : 'Tekan ikon hati pada resep yang kamu suka agar gampang ditemukan lagi saat lapar.',
          actionLabel: _query.isEmpty && widget.onExploreTap != null
              ? 'Jelajahi Resep'
              : null,
          onAction: _query.isEmpty ? widget.onExploreTap : null,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: favorites.length,
      itemBuilder: (context, index) {
        final recipe = favorites[index];
        return RecipeCard(
          recipe: recipe,
          displayTitle: recipeProvider.displayTitleFor(recipe),
          heroTagPrefix: 'fav',
          isFavorite: true,
          compact: recipeProvider.compactCardMode,
          onFavoriteTap: () => recipeProvider.toggleFavorite(recipe),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailPage(
                  recipe: recipe,
                  heroTag: 'recipe_fav_${recipe.id}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
