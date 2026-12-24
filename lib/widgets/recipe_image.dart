import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'recipe_placeholder.dart';

/// Menampilkan gambar resep dari aset lokal (`assets/...`), URL jaringan (`http...`),
/// atau fallback ke [RecipePlaceholder] jika kosong atau gagal dimuat.
class RecipeImage extends StatelessWidget {
  final String thumbnail;
  final String recipeName;
  final double? width;
  final double? height;
  final BoxFit fit;
  final EdgeInsetsGeometry? placeholderPadding;
  final bool showLoadingIndicator;

  const RecipeImage({
    super.key,
    required this.thumbnail,
    required this.recipeName,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholderPadding,
    this.showLoadingIndicator = false,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = thumbnail.trim();
    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }

    if (trimmed.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: trimmed,
        width: width,
        height: height,
        fit: fit,
        placeholder: showLoadingIndicator
            ? (_, _) => Container(
                  width: width,
                  height: height,
                  color: AppColors.primaryLightOf(context),
                  child: const Center(
                    child: Icon(
                      Icons.restaurant_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                )
            : null,
        errorWidget: (_, _, _) => _buildPlaceholder(),
      );
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return RecipePlaceholder(
      recipeName: recipeName,
      width: width,
      height: height,
      padding: placeholderPadding,
    );
  }
}
