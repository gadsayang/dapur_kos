import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/id_labels.dart';
import '../models/recipe_model.dart';
import '../services/translation_service.dart';
import '../state/auth_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_image.dart';
import '../widgets/shimmer_loading.dart';

class DetailPage extends StatefulWidget {
  final Recipe recipe;
  final String? heroTag;

  const DetailPage({super.key, required this.recipe, this.heroTag});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late final TextEditingController _noteController;
  final TextEditingController _reviewController = TextEditingController();
  final Set<int> _checkedIngredients = {};

  late Future<Recipe> _detailFuture;
  late Future<TranslationResult> _translationFuture;
  bool _showOriginal = false;
  int _portionMultiplier = 1;
  int _rating = 5;
  bool _submittingReview = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<RecipeProvider>();
    final savedNote = provider.getNoteForRecipe(widget.recipe.id);
    _noteController = TextEditingController(
      text: savedNote?.content ?? widget.recipe.personalNote,
    );
    _detailFuture = widget.recipe.isLocalRecipe
        ? Future.value(
            savedNote != null
                ? widget.recipe.copyWith(personalNote: savedNote.content)
                : widget.recipe,
          )
        : provider.loadRecipeDetail(widget.recipe);
    _translationFuture = widget.recipe.isLocalRecipe
        ? Future.value(
            TranslationResult(
              recipe: savedNote != null
                  ? widget.recipe.copyWith(personalNote: savedNote.content)
                  : widget.recipe,
              isTranslated: false,
            ),
          )
        : _detailFuture.then((loaded) {
            if (loaded.isLocalRecipe) {
              return TranslationResult(recipe: loaded, isTranslated: false);
            }
            return provider.translateRecipeWithCache(loaded);
          });
  }

  @override
  void dispose() {
    _noteController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _saveNote(Recipe recipe) async {
    FocusScope.of(context).unfocus();
    await context.read<RecipeProvider>().updatePersonalNote(
      recipe.id,
      _noteController.text,
      recipeName: recipe.name,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catatan modifikasi berhasil disimpan')),
    );
  }

  Future<void> _submitReview(Recipe recipe) async {
    final comment = _reviewController.text.trim();
    if (comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis ulasan terlebih dahulu')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submittingReview = true);
    try {
      final author = context.read<AuthProvider>().userName;
      final res = await context.read<RecipeProvider>().submitReview(
        recipeId: recipe.id,
        recipeName: recipe.name,
        author: author,
        rating: _rating,
        comment: comment,
      );
      if (!mounted) return;
      _reviewController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ulasan terkirim (ID #${res['id'] ?? 'baru'})! Terima kasih.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submittingReview = false);
    }
  }

  void _shareRecipe(Recipe recipe) {
    final timeLine = recipe.hasCookTime ? 'Waktu: ${recipe.cookTime}' : '';
    final costLine =
        recipe.hasEstimatedCost ? 'Perkiraan: ${recipe.estimatedCost}' : '';
    final buffer = StringBuffer()
      ..writeln('Resep DapurKos: ${recipe.name}')
      ..writeln('Kategori: ${IdLabels.category(recipe.category)}');
    if (timeLine.isNotEmpty || costLine.isNotEmpty) {
      final meta = [
        if (timeLine.isNotEmpty) timeLine,
        if (costLine.isNotEmpty) costLine,
      ].join(' • ');
      buffer.writeln(meta);
    }
    buffer.writeln();
    if (recipe.ingredients.isNotEmpty) {
      buffer.writeln('Bahan:');
      for (final ing in recipe.ingredients) {
        buffer.writeln('- $ing');
      }
      buffer.writeln();
    }
    buffer.writeln('Yuk masak hemat bareng DapurKos!');
    Share.share(buffer.toString());
  }

  String _scaleIngredient(String ingredient, int multiplier) {
    if (multiplier == 1) return ingredient;
    return ingredient.replaceFirstMapped(RegExp(r'^(\d+(?:\.\d+)?)'), (m) {
      final val = double.tryParse(m.group(1) ?? '');
      if (val == null) return m.group(0)!;
      final scaled = val * multiplier;
      return scaled == scaled.roundToDouble()
          ? scaled.toInt().toString()
          : scaled.toStringAsFixed(1);
    });
  }

  List<String> _parseInstructionSteps(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return lines
        .map((line) => line.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), ''))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final isFavorite = provider.isFavorite(widget.recipe.id);
    final heroTag = widget.heroTag ?? 'recipe_detail_${widget.recipe.id}';

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      body: FutureBuilder<Recipe>(
        future: _detailFuture,
        initialData: widget.recipe,
        builder: (context, snapshot) {
          final baseRecipe = snapshot.data ?? widget.recipe;
          final isLoadingDetail =
              !widget.recipe.isLocalRecipe &&
              snapshot.connectionState == ConnectionState.waiting &&
              !baseRecipe.hasFullDetails;

          return FutureBuilder<TranslationResult>(
            future: _translationFuture,
            initialData: widget.recipe.isLocalRecipe
                ? TranslationResult(recipe: baseRecipe, isTranslated: false)
                : null,
            builder: (context, transSnap) {
              final transResult = transSnap.data;
              final isTranslating =
                  !baseRecipe.isLocalRecipe &&
                  !isLoadingDetail &&
                  transSnap.connectionState == ConnectionState.waiting;
              final canToggleTranslation =
                  transResult != null && transResult.isTranslated;
              final recipe = (canToggleTranslation && !_showOriginal)
                  ? transResult.recipe
                  : baseRecipe;
              final displayName = (canToggleTranslation && !_showOriginal)
                  ? transResult.recipe.name
                  : ((_showOriginal)
                      ? baseRecipe.name
                      : provider.displayTitleFor(baseRecipe));
              final categoryLabel = _showOriginal
                  ? baseRecipe.category
                  : IdLabels.category(recipe.category);
              final areaLabel = _showOriginal
                  ? baseRecipe.area
                  : IdLabels.area(recipe.area);
              final steps = _parseInstructionSteps(recipe.instructions);
              final totalIngredients = recipe.ingredients.length;

              return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 250,
                pinned: true,
                stretch: true,
                backgroundColor: AppColors.surfaceOf(context),
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag: heroTag,
                    child: RecipeImage(
                      thumbnail: recipe.thumbnail,
                      recipeName: displayName,
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: () => _shareRecipe(recipe),
                    tooltip: 'Bagikan resep',
                    icon: const Icon(Icons.share_rounded),
                  ),
                  IconButton(
                    onPressed: () => provider.toggleFavorite(baseRecipe),
                    tooltip: isFavorite
                        ? 'Hapus dari favorit'
                        : 'Simpan favorit',
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite ? AppColors.heartRed : null,
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _BadgeChip(
                            label: categoryLabel,
                            bgColor: AppColors.primaryLightOf(context),
                            textColor: AppColors.primary,
                          ),
                          if (areaLabel.isNotEmpty)
                            _BadgeChip(
                              label: areaLabel,
                              bgColor: AppColors.accentYellow.withValues(
                                alpha: 0.2,
                              ),
                              textColor: AppColors.isDark(context)
                                  ? AppColors.accentYellow
                                  : const Color(0xFF8C6200),
                            ),
                          if (recipe.isLocalRecipe)
                            _BadgeChip(
                              label: 'Resep lokal',
                              bgColor: AppColors.successGreen.withValues(
                                alpha: 0.15,
                              ),
                              textColor: AppColors.successGreen,
                            ),
                        ],
                      ),
                      if (isTranslating) ...[
                        const SizedBox(height: 10),
                        ValueListenableBuilder<bool>(
                          valueListenable:
                              TranslationService.instance.isDownloadingModels,
                          builder: (context, isDownloading, _) {
                            return Row(
                              children: [
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isDownloading
                                        ? 'Mengunduh model terjemahan...'
                                        : 'Menerjemahkan resep ke Bahasa Indonesia...',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ] else if (canToggleTranslation) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.translate_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _showOriginal
                                    ? 'Menampilkan teks asli (Inggris)'
                                    : 'Diterjemahkan otomatis (ID)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() => _showOriginal = !_showOriginal);
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                _showOriginal ? 'Terjemahkan' : 'Lihat asli',
                              ),
                            ),
                          ],
                        ),
                      ] else if (!baseRecipe.isLocalRecipe &&
                          (transSnap.hasError ||
                              (transResult != null &&
                                  !transResult.isTranslated))) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentYellow.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  transResult?.message ??
                                      'Terjemahan belum tersedia, menampilkan teks asli',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        displayName,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.borderOf(context),
                          ),
                          boxShadow: AppTheme.softShadowOf(context),
                        ),
                        child: Row(
                          children: [
                            if (recipe.hasCookTime) ...[
                              Expanded(
                                child: _QuickStat(
                                  icon: Icons.schedule_rounded,
                                  label: 'Waktu',
                                  value: recipe.cookTime!,
                                ),
                              ),
                              _StatDivider(),
                            ],
                            if (recipe.hasEstimatedCost) ...[
                              Expanded(
                                child: _QuickStat(
                                  icon: Icons.savings_outlined,
                                  label: 'Perkiraan',
                                  value: recipe.estimatedCost!,
                                ),
                              ),
                              _StatDivider(),
                            ],
                            Expanded(
                              child: _QuickStat(
                                icon: Icons.restaurant_menu_rounded,
                                label: 'Bahan',
                                value: '$totalIngredients bahan',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (isLoadingDetail)
                        const RecipeCardShimmer(itemCount: 2)
                      else ...[
                        // Portion adjustment + Ingredients
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Bahan-bahan',
                              style: TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderOf(context),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: _portionMultiplier > 1
                                        ? () => setState(
                                            () => _portionMultiplier--,
                                          )
                                        : null,
                                    icon: const Icon(
                                      Icons.remove_rounded,
                                      size: 18,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    '${_portionMultiplier}x Porsi',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _portionMultiplier < 6
                                        ? () => setState(
                                            () => _portionMultiplier++,
                                          )
                                        : null,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (recipe.ingredients.isEmpty)
                          Text(
                            'Daftar bahan belum tersedia untuk resep ini.',
                            style: TextStyle(
                              color: AppColors.textSecondaryOf(context),
                            ),
                          )
                        else
                          Material(
                            color: AppColors.surfaceOf(context),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: AppColors.borderOf(context),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: List.generate(
                                recipe.ingredients.length,
                                (index) {
                                  final checked = _checkedIngredients.contains(
                                    index,
                                  );
                                  final text = _scaleIngredient(
                                    recipe.ingredients[index],
                                    _portionMultiplier,
                                  );
                                  return CheckboxListTile(
                                    value: checked,
                                    activeColor: AppColors.primary,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    dense: true,
                                    title: Text(
                                      text,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: checked
                                            ? AppColors.textMutedOf(context)
                                            : AppColors.textPrimaryOf(context),
                                        decoration: checked
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _checkedIngredients.add(index);
                                        } else {
                                          _checkedIngredients.remove(index);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        const SizedBox(height: 22),

                        // Steps
                        Text(
                          'Langkah Memasak',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (steps.isEmpty)
                          Text(
                            'Instruksi memasak belum tersedia.',
                            style: TextStyle(
                              color: AppColors.textSecondaryOf(context),
                            ),
                          )
                        else
                          ...List.generate(steps.length, (index) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.borderOf(context),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor: AppColors.primary,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      steps[index],
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textPrimaryOf(context),
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                      const SizedBox(height: 20),

                      // Personal Modification Note
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.noteBgOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.noteBorderOf(context),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.sticky_note_2_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Catatan Modifikasi Anak Kos',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _noteController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText:
                                    'Tulis modifikasi bumbu atau takaran hemat versimu...',
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => _saveNote(recipe),
                              icon: const Icon(Icons.save_rounded, size: 18),
                              label: const Text('Simpan Catatan'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Review Form (POST JSONPlaceholder)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.borderOf(context),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Kirim Ulasan Resep',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(5, (index) {
                                final star = index + 1;
                                return IconButton(
                                  onPressed: () =>
                                      setState(() => _rating = star),
                                  icon: Icon(
                                    star <= _rating
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    color: AppColors.accentYellow,
                                    size: 28,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _reviewController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText:
                                    'Bagaimana rasanya? Bagikan pengalaman masakmu...',
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _submittingReview
                                  ? null
                                  : () => _submitReview(recipe),
                              icon: _submittingReview
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded, size: 18),
                              label: Text(
                                _submittingReview
                                    ? 'Mengirim...'
                                    : 'Kirim Ulasan',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
            },
          );
        },
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _BadgeChip({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _QuickStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 34, color: AppColors.borderOf(context));
  }
}
