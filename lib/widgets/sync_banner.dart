import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';

class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isOffline = context.select<RecipeProvider, bool>((p) => p.isOffline);
    final isSyncing = context.select<RecipeProvider, bool>((p) => p.isSyncing);
    final pendingCount = context.select<RecipeProvider, int>(
      (p) => p.pendingSyncCount,
    );

    if (!isOffline && !isSyncing && pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final Color bgColor;
    final Color fgColor;
    final IconData icon;
    final String text;

    if (isSyncing) {
      bgColor = AppColors.primary.withValues(alpha: 0.14);
      fgColor = AppColors.primary;
      icon = Icons.sync_rounded;
      text = 'Menyinkronkan data ke cloud...';
    } else if (isOffline) {
      bgColor = AppColors.warningAmber.withValues(alpha: 0.16);
      fgColor = AppColors.isDark(context)
          ? AppColors.accentYellow
          : const Color(0xFF9E6B00);
      icon = Icons.cloud_off_rounded;
      text = pendingCount > 0
          ? 'Mode Luring • $pendingCount perubahan menunggu sinkronisasi'
          : 'Mode Luring • Menampilkan data tersimpan';
    } else {
      bgColor = AppColors.primary.withValues(alpha: 0.12);
      fgColor = AppColors.primary;
      icon = Icons.cloud_upload_outlined;
      text = '$pendingCount perubahan belum tersinkronisasi';
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: bgColor,
      child: Row(
        children: [
          Icon(icon, size: 17, color: fgColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fgColor,
              ),
            ),
          ),
          if (!isOffline && !isSyncing && pendingCount > 0)
            TextButton(
              onPressed: () => context.read<RecipeProvider>().syncPendingData(),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Sinkronkan', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
