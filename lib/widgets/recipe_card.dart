import 'package:flutter/material.dart';

import '../core/id_labels.dart';
import '../models/recipe_model.dart';
import '../theme/app_theme.dart';
import 'recipe_image.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final String? displayTitle;
  final bool isFavorite;
  final bool compact;
  final String heroTagPrefix;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  const RecipeCard({
    super.key,
    required this.recipe,
    this.displayTitle,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
    this.compact = false,
    this.heroTagPrefix = 'list',
  });

  @override
  Widget build(BuildContext context) {
    final imageSize = compact ? 74.0 : 90.0;
    final title = (displayTitle != null && displayTitle!.trim().isNotEmpty)
        ? displayTitle!
        : recipe.name;
    final categoryLabel = IdLabels.category(recipe.category);
    final areaLabel = IdLabels.area(recipe.area);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
        boxShadow: AppTheme.softShadowOf(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(compact ? 10 : 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Hero(
                  tag: 'recipe_${heroTagPrefix}_${recipe.id}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: RecipeImage(
                      thumbnail: recipe.thumbnail,
                      recipeName: title,
                      width: imageSize,
                      height: imageSize,
                      showLoadingIndicator: true,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLightOf(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              categoryLabel,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (areaLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentYellow.withValues(
                                  alpha: 0.18,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                areaLabel,
                                style: TextStyle(
                                  color: AppColors.isDark(context)
                                      ? AppColors.accentYellow
                                      : const Color(0xFF8C6200),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (recipe.isLocalRecipe)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.successGreen.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Resep lokal',
                                style: TextStyle(
                                  color: AppColors.successGreen,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimaryOf(context),
                          fontSize: compact ? 14.5 : 15.5,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (recipe.hasCookTime || recipe.hasEstimatedCost) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (recipe.hasCookTime) ...[
                              Icon(
                                Icons.schedule_rounded,
                                size: 13.5,
                                color: AppColors.textSecondaryOf(context),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  recipe.cookTime!,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondaryOf(context),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                            if (recipe.hasCookTime && recipe.hasEstimatedCost)
                              const SizedBox(width: 10),
                            if (recipe.hasEstimatedCost) ...[
                              const Icon(
                                Icons.savings_outlined,
                                size: 13.5,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Perkiraan ${recipe.estimatedCost!}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onFavoriteTap,
                  tooltip: isFavorite ? 'Hapus dari favorit' : 'Tambah favorit',
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      key: ValueKey(isFavorite),
                      color: isFavorite
                          ? AppColors.heartRed
                          : AppColors.textMutedOf(context),
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
