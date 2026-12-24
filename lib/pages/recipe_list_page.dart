import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recipe_model.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_card.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/state_placeholder.dart';
import 'detail_page.dart';

class RecipeListPage extends StatefulWidget {
  final String title;
  final List<Recipe>? initialRecipes;
  final String? categoryFilter;
  final String? areaFilter;

  const RecipeListPage({
    super.key,
    required this.title,
    this.initialRecipes,
    this.categoryFilter,
    this.areaFilter,
  });

  @override
  State<RecipeListPage> createState() => _RecipeListPageState();
}

class _RecipeListPageState extends State<RecipeListPage> {
  Future<List<Recipe>>? _future;

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipes == null) {
      _load();
    }
  }

  void _load() {
    setState(() {
      _future = context.read<RecipeProvider>().searchOrFilterRecipes(
        category: widget.categoryFilter,
        area: widget.areaFilter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final recipeProvider = context.watch<RecipeProvider>();

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(title: Text(widget.title)),
      body: widget.initialRecipes != null
          ? _buildList(widget.initialRecipes!, recipeProvider)
          : FutureBuilder<List<Recipe>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: RecipeCardShimmer(itemCount: 5),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: StatePlaceholder(
                      icon: Icons.wifi_off_rounded,
                      title: 'Gagal Memuat Resep',
                      message: snapshot.error.toString(),
                      actionLabel: 'Coba lagi',
                      onAction: _load,
                      accentColor: AppColors.accentRed,
                    ),
                  );
                }
                final items = snapshot.data ?? [];
                return _buildList(items, recipeProvider);
              },
            ),
    );
  }

  Widget _buildList(List<Recipe> items, RecipeProvider provider) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: StatePlaceholder(
          icon: Icons.restaurant_menu_rounded,
          title: 'Belum Ada Resep',
          message: 'Tidak ada resep ditemukan untuk kategori ini.',
          actionLabel: widget.initialRecipes == null ? 'Coba lagi' : null,
          onAction: widget.initialRecipes == null ? _load : null,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final recipe = items[index];
        return RecipeCard(
          recipe: recipe,
          displayTitle: provider.displayTitleFor(recipe),
          heroTagPrefix: 'all_${widget.title}',
          isFavorite: provider.isFavorite(recipe.id),
          compact: provider.compactCardMode,
          onFavoriteTap: () => provider.toggleFavorite(recipe),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailPage(
                  recipe: recipe,
                  heroTag: 'recipe_all_${widget.title}_${recipe.id}',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
