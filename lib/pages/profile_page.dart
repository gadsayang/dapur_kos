import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../state/recipe_provider.dart';
import '../theme/app_theme.dart';
import 'notes_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final recipeProvider = context.watch<RecipeProvider>();
    final favoriteCount = recipeProvider.favoriteRecipes.length;
    final notesCount = recipeProvider.savedNotesCount;
    final initials = auth.userName.trim().isNotEmpty
        ? auth.userName.trim()[0].toUpperCase()
        : 'A';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Akun Saya',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Profil & Pengaturan',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),

          // Profile Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
              boxShadow: AppTheme.softShadowOf(context),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.primaryLightOf(context),
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            auth.userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: AppColors.borderOf(context)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileSummaryItem(
                        icon: Icons.favorite_rounded,
                        iconColor: AppColors.heartRed,
                        label: 'Resep Favorit',
                        value: '$favoriteCount',
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 32,
                      color: AppColors.borderOf(context),
                    ),
                    Expanded(
                      child: _ProfileSummaryItem(
                        icon: Icons.sticky_note_2_rounded,
                        iconColor: AppColors.primary,
                        label: 'Catatan Masak',
                        value: '$notesCount',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Menu: Catatan Modifikasi
          Material(
            color: AppColors.surfaceOf(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.borderOf(context)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.sticky_note_2_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Catatan Modifikasi Saya',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('$notesCount catatan tersimpan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotesPage()),
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.view_agenda_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Mode Kartu Ringkas',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Tampilkan lebih banyak resep di layar'),
                  value: recipeProvider.compactCardMode,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => recipeProvider.setCompactCardMode(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Theme Selection
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tema Tampilan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded, size: 17),
                      label: Text('Gelap'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.settings_suggest_rounded, size: 17),
                      label: Text('Sistem'),
                    ),
                  ],
                  selected: {
                    recipeProvider.themeMode == ThemeMode.dark
                        ? ThemeMode.dark
                        : ThemeMode.system,
                  },
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) {
                      recipeProvider.setThemeMode(set.first);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Sync Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Row(
              children: [
                Icon(
                  recipeProvider.isOffline
                      ? Icons.cloud_off_rounded
                      : Icons.cloud_done_rounded,
                  color: recipeProvider.isOffline
                      ? AppColors.warningAmber
                      : AppColors.successGreen,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipeProvider.isOffline
                            ? 'Status: Luring'
                            : 'Status: Daring',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      Text(
                        recipeProvider.pendingSyncCount > 0
                            ? '${recipeProvider.pendingSyncCount} data menunggu sinkronisasi'
                            : 'Semua data tersinkronisasi',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: recipeProvider.isOffline || recipeProvider.isSyncing
                      ? null
                      : () => recipeProvider.syncPendingData(),
                  child: const Text('Sinkronkan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: () => context.read<AuthProvider>().logout(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.heartRed,
              backgroundColor: AppColors.surfaceOf(context),
              side: BorderSide(
                color: AppColors.heartRed.withValues(alpha: 0.45),
                width: 1.2,
              ),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text(
              'Keluar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSummaryItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _ProfileSummaryItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
