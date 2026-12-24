import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/recipe_provider.dart';
import '../storage/local_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/state_placeholder.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  Future<void> _showNoteDialog(
    BuildContext context, {
    RecipeNote? existing,
  }) async {
    final nameController = TextEditingController(
      text: existing?.recipeName ?? '',
    );
    final contentController = TextEditingController(
      text: existing?.content ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Catatan' : 'Edit Catatan'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Resep / Judul',
                    hintText: 'Contoh: Nasi Goreng Telur',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama resep wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: contentController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Modifikasi',
                    hintText: 'Contoh: Kurangi garam, tambah cabai rawit...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Isi catatan tidak boleh kosong'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true && context.mounted) {
      final nowId = DateTime.now().millisecondsSinceEpoch.toString();
      await context.read<RecipeProvider>().saveNote(
        id: existing?.id ?? 'note_$nowId',
        recipeId: existing?.recipeId ?? 'custom_$nowId',
        recipeName: nameController.text.trim(),
        content: contentController.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan modifikasi disimpan')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notes = context.select<RecipeProvider, List<RecipeNote>>(
      (p) => p.notes,
    );

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(title: const Text('Catatan Modifikasi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNoteDialog(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: notes.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: StatePlaceholder(
                icon: Icons.sticky_note_2_outlined,
                title: 'Belum Ada Catatan',
                message:
                    'Simpan modifikasi bumbu, takaran hemat, atau tips masak versimu di sini.',
                actionLabel: 'Buat Catatan',
                onAction: () => _showNoteDialog(context),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: notes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final note = notes[index];
                final isSynced = note.syncStatus == 'synced';
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(context)),
                    boxShadow: AppTheme.softShadowOf(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              note.recipeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (isSynced
                                          ? AppColors.successGreen
                                          : AppColors.warningAmber)
                                      .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isSynced ? 'Tersinkron' : 'Menunggu',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSynced
                                    ? AppColors.successGreen
                                    : AppColors.warningAmber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        note.content,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondaryOf(context),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                _showNoteDialog(context, existing: note),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Edit'),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            onPressed: () {
                              context.read<RecipeProvider>().deleteNote(
                                note.id,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Catatan dihapus'),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accentRed,
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Hapus'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
