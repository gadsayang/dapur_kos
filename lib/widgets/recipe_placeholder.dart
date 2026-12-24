import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Placeholder kartu dengan gradien oranye-ke-kuning, emoji makanan besar
/// berdasarkan kata kunci nama resep, serta nama resep.
class RecipePlaceholder extends StatelessWidget {
  final String recipeName;
  final double? width;
  final double? height;
  final bool showName;
  final EdgeInsetsGeometry? padding;

  const RecipePlaceholder({
    super.key,
    required this.recipeName,
    this.width,
    this.height,
    this.showName = true,
    this.padding,
  });

  static String emojiForRecipe(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('nasi')) return '🍛';
    if (lower.contains('mi') || lower.contains('mie')) return '🍜';
    if (lower.contains('tempe')) return '🧆';
    if (lower.contains('sayur') ||
        lower.contains('kangkung') ||
        lower.contains('sawi') ||
        lower.contains('bayam') ||
        lower.contains('tumis')) {
      return '🥬';
    }
    if (lower.contains('telur')) return '🍳';
    return '🍽️';
  }

  @override
  Widget build(BuildContext context) {
    final emoji = emojiForRecipe(recipeName);

    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            Color(0xFFF57C00),
            AppColors.accentYellow,
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minSide = constraints.biggest.shortestSide;
          final isTiny = minSide < 100;
          final isMedium = minSide >= 100 && minSide < 160;
          final emojiSize = isTiny ? 28.0 : (isMedium ? 38.0 : 62.0);
          final fontSize = isTiny ? 9.5 : (isMedium ? 11.5 : 17.0);
          final resolvedPadding = padding ??
              EdgeInsets.symmetric(
                horizontal: isTiny ? 4 : (isMedium ? 10 : 24),
                vertical: isTiny ? 4 : (isMedium ? 8 : 16),
              );

          return Padding(
            padding: resolvedPadding,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  emoji,
                  style: TextStyle(fontSize: emojiSize, height: 1.1),
                ),
                if (showName && recipeName.trim().isNotEmpty) ...[
                  SizedBox(height: isTiny ? 3 : 6),
                  Text(
                    recipeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      shadows: const [
                        Shadow(
                          color: Color(0x66000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
