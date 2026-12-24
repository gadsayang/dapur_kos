import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/id_labels.dart';
import '../models/meal_category.dart';
import '../models/recipe_model.dart';
import '../state/auth_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_image.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/state_placeholder.dart';
import '../widgets/sync_banner.dart';
import 'detail_page.dart';
import 'explore_page.dart';
import 'favorite_page.dart';
import 'profile_page.dart';
import 'recipe_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<RecipeProvider>().loadHomeSections();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeFeedView(
        onSearchTap: () => setState(() => _selectedIndex = 1),
        onProfileTap: () => setState(() => _selectedIndex = 3),
      ),
      const ExplorePage(),
      FavoritePage(onExploreTap: () => setState(() => _selectedIndex = 1)),
      const ProfilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            const SyncBanner(),
            Expanded(
              child: IndexedStack(index: _selectedIndex, children: pages),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          border: Border(
            top: BorderSide(color: AppColors.borderOf(context), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: AppColors.surfaceOf(context),
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textMutedOf(context),
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore_rounded),
              label: 'Jelajah',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border_rounded),
              activeIcon: Icon(Icons.favorite_rounded),
              label: 'Favorit',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFeedView extends StatelessWidget {
  final VoidCallback onSearchTap;
  final VoidCallback onProfileTap;

  const _HomeFeedView({
    required this.onSearchTap,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<RecipeProvider>();
    final initials = auth.userName.trim().isNotEmpty
        ? auth.userName.trim()[0].toUpperCase()
        : 'D';

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => provider.loadHomeSections(forceRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${auth.userName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Mau masak apa hari ini?',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: onProfileTap,
                  borderRadius: BorderRadius.circular(24),
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primaryLightOf(context),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: onSearchTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: AppColors.textMutedOf(context),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cari resep, bahan, atau kategori...',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            if (provider.isHomeLoading &&
                provider.popularRecipes.isEmpty &&
                provider.localRecipes.isEmpty) ...[
              const HorizontalRecipeShimmer(),
              const SizedBox(height: 20),
              const RecipeCardShimmer(itemCount: 3),
            ] else ...[
              if (provider.localRecipes.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Resep Anak Kos',
                  onSeeAll: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecipeListPage(
                        title: 'Resep Anak Kos',
                        initialRecipes: provider.localRecipes,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _HorizontalRecipeList(
                  recipes: provider.localRecipes,
                  prefix: 'local',
                ),
                const SizedBox(height: 22),
              ],
              if (provider.homeError != null &&
                  provider.popularRecipes.isEmpty &&
                  provider.indonesianRecipes.isEmpty) ...[
                StatePlaceholder(
                  icon: Icons.wifi_off_rounded,
                  title: 'Gagal Memuat Beranda',
                  message: provider.homeError!,
                  actionLabel: 'Coba lagi',
                  onAction: () => provider.loadHomeSections(forceRefresh: true),
                  accentColor: AppColors.accentRed,
                ),
              ] else ...[
                if (provider.recipeOfTheDay != null) ...[
                _SectionHeader(
                  title: 'Resep Hari Ini',
                  onSeeAll: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailPage(
                        recipe: provider.recipeOfTheDay!,
                        heroTag: 'recipe_today_${provider.recipeOfTheDay!.id}',
                      ),
                    ),
                  ),
                  seeAllLabel: 'Buka',
                ),
                const SizedBox(height: 10),
                _FeaturedRecipeBanner(recipe: provider.recipeOfTheDay!),
                const SizedBox(height: 22),
              ],

              if (provider.categories.isNotEmpty) ...[
                const _SectionHeader(title: 'Kategori'),
                const SizedBox(height: 10),
                _CategoryCarousel(categories: provider.categories),
                const SizedBox(height: 22),
              ],

              if (provider.indonesianRecipes.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Khas Indonesia',
                  onSeeAll: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecipeListPage(
                        title: 'Khas Indonesia',
                        initialRecipes: provider.indonesianRecipes,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _HorizontalRecipeList(
                  recipes: provider.indonesianRecipes,
                  prefix: 'indo',
                ),
                const SizedBox(height: 22),
              ],

              if (provider.budgetQuickRecipes.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Hemat dan Cepat',
                  onSeeAll: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecipeListPage(
                        title: 'Hemat dan Cepat',
                        initialRecipes: provider.budgetQuickRecipes,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _HorizontalRecipeList(
                  recipes: provider.budgetQuickRecipes,
                  prefix: 'budget',
                ),
                const SizedBox(height: 22),
              ],

              if (provider.popularRecipes.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Populer',
                  onSeeAll: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecipeListPage(
                        title: 'Populer',
                        initialRecipes: provider.popularRecipes,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _HorizontalRecipeList(
                  recipes: provider.popularRecipes,
                  prefix: 'popular',
                ),
              ],
            ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;

  const _SectionHeader({
    required this.title,
    this.onSeeAll,
    this.seeAllLabel = 'Lihat semua',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(seeAllLabel),
          ),
      ],
    );
  }
}

class _FeaturedRecipeBanner extends StatelessWidget {
  final Recipe recipe;

  const _FeaturedRecipeBanner({required this.recipe});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final title = provider.displayTitleFor(recipe);
    final categoryLabel = IdLabels.category(recipe.category);
    final areaLabel = IdLabels.area(recipe.area);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailPage(
              recipe: recipe,
              heroTag: 'recipe_today_${recipe.id}',
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 185,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.softShadowOf(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'recipe_today_${recipe.id}',
              child: RecipeImage(
                thumbnail: recipe.thumbnail,
                recipeName: title,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.1),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentYellow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$categoryLabel${areaLabel.isNotEmpty ? ' • $areaLabel' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F1D1B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCarousel extends StatelessWidget {
  final List<MealCategory> categories;

  const _CategoryCarousel({required this.categories});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final catLabel = IdLabels.category(cat.name);
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RecipeListPage(
                    title: catLabel,
                    categoryFilter: cat.name,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Text(
                catLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalRecipeList extends StatelessWidget {
  final List<Recipe> recipes;
  final String prefix;

  const _HorizontalRecipeList({required this.recipes, required this.prefix});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final displayList = recipes.take(8).toList();

    return SizedBox(
      height: 212,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: displayList.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final recipe = displayList[index];
          final isFav = provider.isFavorite(recipe.id);
          final title = provider.displayTitleFor(recipe);
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailPage(
                    recipe: recipe,
                    heroTag: 'recipe_${prefix}_${recipe.id}',
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 162,
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
                boxShadow: AppTheme.softShadowOf(context),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Hero(
                        tag: 'recipe_${prefix}_${recipe.id}',
                        child: RecipeImage(
                          thumbnail: recipe.thumbnail,
                          recipeName: title,
                          width: 162,
                          height: 112,
                          placeholderPadding: const EdgeInsets.fromLTRB(
                            10,
                            28,
                            10,
                            8,
                          ),
                        ),
                      ),
                      if (recipe.isLocalRecipe)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Resep lokal',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => provider.toggleFavorite(recipe),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 17,
                                color: isFav
                                    ? AppColors.heartRed
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                              height: 1.25,
                            ),
                          ),
                          if (recipe.hasCookTime || recipe.hasEstimatedCost)
                            Row(
                              children: [
                                if (recipe.hasCookTime) ...[
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 12.5,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      recipe.cookTime!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondaryOf(context),
                                      ),
                                    ),
                                  ),
                                ],
                                if (recipe.hasCookTime &&
                                    recipe.hasEstimatedCost)
                                  const SizedBox(width: 6),
                                if (recipe.hasEstimatedCost)
                                  Flexible(
                                    child: Text(
                                      'Perkiraan ${recipe.estimatedCost!}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            Text(
                              IdLabels.category(recipe.category),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
