import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/id_labels.dart';
import '../models/recipe_model.dart';
import '../services/meal_api_service.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_card.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/state_placeholder.dart';
import 'detail_page.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _query = '';
  String _selectedCategory = 'Semua';
  String _selectedArea = 'Semua';
  Future<List<Recipe>>? _searchFuture;

  @override
  void initState() {
    super.initState();
    _searchFuture = context.read<RecipeProvider>().searchOrFilterRecipes(
      query: _query,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
      });
      _runSearch();
    });
  }

  void _runSearch() {
    setState(() {
      _searchFuture = context.read<RecipeProvider>().searchOrFilterRecipes(
        query: _query,
        category: _selectedCategory == 'Semua' ? null : _selectedCategory,
        area: _selectedArea == 'Semua' ? null : _selectedArea,
      );
    });
  }

  void _applyHistory(String term) {
    _searchController.text = term;
    _searchController.selection = TextSelection.collapsed(offset: term.length);
    setState(() {
      _query = term;
    });
    _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final categories = [
      'Semua',
      'Hemat',
      ...provider.categories.take(8).map((c) => c.name),
    ];
    if (categories.length == 2) {
      categories.addAll(['Chicken', 'Beef', 'Seafood', 'Vegetarian', 'Pasta']);
    }

    const curatedAreas = [
      'Indonesian',
      'Malaysian',
      'Japanese',
      'Chinese',
      'Thai',
      'Vietnamese',
      'Italian',
      'Spanish',
      'Turkish',
      'British',
      'Greek',
      'Mexican',
      'Algerian',
      'Moroccan',
    ];
    final availableAreas = provider.areas.isNotEmpty
        ? curatedAreas
            .where((a) => a == 'Indonesian' || provider.areas.contains(a))
            .toList()
        : curatedAreas.take(8).toList();
    final areas = ['Semua', ...availableAreas];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jelajah Resep',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: _onQueryChanged,
            onSubmitted: (val) {
              _debounce?.cancel();
              setState(() => _query = val.trim());
              _runSearch();
            },
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari resep, bahan, atau menu hemat...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColors.textSecondaryOf(context),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                        _runSearch();
                      },
                    )
                  : null,
            ),
          ),
          if (provider.searchHistory.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Riwayat Pencarian',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
                InkWell(
                  onTap: () => provider.clearSearchHistory(),
                  child: const Text(
                    'Hapus semua',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: provider.searchHistory.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final term = provider.searchHistory[index];
                  return InputChip(
                    label: Text(term, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _applyHistory(term),
                    onDeleted: () => provider.removeSearchHistory(term),
                    deleteIconColor: AppColors.textMutedOf(context),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.surfaceOf(context),
                    side: BorderSide(color: AppColors.borderOf(context)),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Kategori',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final selected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(IdLabels.category(cat)),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : AppColors.textPrimaryOf(context),
                  ),
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat);
                    _runSearch();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Asal Masakan',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: areas.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final area = areas[index];
                final selected = _selectedArea == area;
                return ChoiceChip(
                  label: Text(IdLabels.area(area)),
                  selected: selected,
                  selectedColor: AppColors.accentYellow,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? const Color(0xFF1F1D1B)
                        : AppColors.textPrimaryOf(context),
                  ),
                  onSelected: (_) {
                    setState(() => _selectedArea = area);
                    _runSearch();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<Recipe>>(
              future: _searchFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SingleChildScrollView(
                    child: RecipeCardShimmer(itemCount: 4),
                  );
                }

                if (snapshot.hasError) {
                  final err = snapshot.error;
                  final isTimeout = err is MealApiException && err.isTimeout;
                  return SingleChildScrollView(
                    child: StatePlaceholder(
                      icon: isTimeout
                          ? Icons.timer_off_rounded
                          : Icons.wifi_off_rounded,
                      title: isTimeout
                          ? 'Koneksi Habis Waktu'
                          : 'Gagal Memuat Resep',
                      message: err.toString(),
                      actionLabel: 'Coba lagi',
                      onAction: _runSearch,
                      accentColor: AppColors.accentRed,
                    ),
                  );
                }

                final results = snapshot.data ?? [];
                if (results.isEmpty) {
                  return SingleChildScrollView(
                    child: StatePlaceholder(
                      icon: Icons.search_off_rounded,
                      title: 'Resep Tidak Ditemukan',
                      message:
                          'Coba kata kunci lain atau ubah filter kategori dan asal masakan.',
                      actionLabel: 'Atur Ulang Filter',
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _selectedCategory = 'Semua';
                          _selectedArea = 'Semua';
                        });
                        _runSearch();
                      },
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final recipe = results[index];
                    return RecipeCard(
                      recipe: recipe,
                      displayTitle: provider.displayTitleFor(recipe),
                      heroTagPrefix: 'explore',
                      isFavorite: provider.isFavorite(recipe.id),
                      compact: provider.compactCardMode,
                      onFavoriteTap: () => provider.toggleFavorite(recipe),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailPage(
                              recipe: recipe,
                              heroTag: 'recipe_explore_${recipe.id}',
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
