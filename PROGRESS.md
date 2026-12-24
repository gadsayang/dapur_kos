# PROGRESS DapurKos

Panduan status: `[x]` selesai, `[ ]` belum/berlanjut.

## P0 - Audit & Persiapan
- [x] Audit menyeluruh kode yang ada dan tulis `docs/AUDIT.md`
- [x] Buat `PROGRESS.md` di root proyek

## P1 - Core Architecture, API, Local Storage & Offline-First
- [x] Tambah dependency yang diperlukan (`connectivity_plus`, `flutter_local_notifications`, `shimmer`, `share_plus`, `cached_network_image`, dev: `flutter_launcher_icons`, `flutter_native_splash`, `integration_test`)
- [x] Buat `lib/services/meal_api_service.dart` (8 endpoint TheMealDB + JSONPlaceholder POST + timeout 10s + custom exception)
- [x] Buat `lib/storage/local_storage_service.dart` (`shared_preferences` tema & riwayat pencarian; SQLite 3 tabel: `favorites`, `search_cache`, `notes` dengan CRUD parameterized & `sync_status`)
- [x] Perbarui `lib/state/recipe_provider.dart` (integrasi API, cache, favorites, notes, search history, theme mode, connectivity & auto-sync)

## P2 - Firebase Auth, Firestore, Rules & FCM
- [x] Buat `lib/services/firebase_service.dart` (Auth, Firestore `users/{uid}/favorites` & `users/{uid}/notes` realtime stream, FCM token, izin Android 13+, foreground `flutter_local_notifications`, background & terminated handler)
- [x] Perbarui `lib/state/auth_provider.dart` (Firebase Auth email/password, session listener, fallback error pesan Bahasa Indonesia)
- [x] Buat `lib/auth_gate.dart` (`StreamBuilder` authStateChanges + inisialisasi sinkronisasi/FCM)
- [x] Buat `firestore.rules` (batasi akses hanya ke `users/{request.auth.uid}/**`)

## P3 - Identitas Visual, Ikon, Splash, Tema & Manifest
- [x] Perbarui `android/app/src/main/AndroidManifest.xml` (nama `"DapurKos"`, izin `INTERNET`, `POST_NOTIFICATIONS`, notification channel metadata)
- [x] Konfigurasi `flutter_launcher_icons` & `flutter_native_splash` dari `assets/app_icon.png` / `assets/splash_logo.png` dan jalankan generator
- [x] Perbarui `lib/theme/app_theme.dart` (oranye hangat `#E65100`, aksen kuning `#F5B800`, merah `#D32F2F`, mode terang & gelap) dan hubungkan ke `lib/main.dart`

## P4 - Halaman & Polish UI/UX
- [x] Buat `lib/widgets/shimmer_loading.dart` & `lib/widgets/state_placeholder.dart` (empty/error/offline state + tombol "Coba lagi") & `lib/widgets/sync_banner.dart`
- [x] Perbarui `lib/widgets/recipe_card.dart` (adaptif dark mode, `Hero` tag, badges)
- [x] Perbarui `lib/pages/home_page.dart` (BottomNavigationBar: Beranda, Jelajah, Favorit, Profil; Beranda dengan 5 section API + "Lihat semua")
- [x] Buat `lib/pages/explore_page.dart` (pencarian debounce, chip filter kategori & area, riwayat pencarian, `FutureBuilder` 4 kondisi)
- [x] Buat `lib/pages/recipe_list_page.dart` (halaman daftar penuh untuk "Lihat semua")
- [x] Perbarui `lib/pages/detail_page.dart` (`SliverAppBar` + `Hero`, bahan checklist, langkah bernomor, favorit, bagikan, catatan modifikasi, form ulasan POST)
- [x] Buat `lib/pages/notes_page.dart` (halaman CRUD Catatan Modifikasi)
- [x] Perbarui `lib/pages/favorite_page.dart` (realtime `StreamBuilder` / offline fallback, cari, hapus)
- [x] Perbarui `lib/pages/profile_page.dart` (akun, toggle tema, status sinkronisasi, tombol ke Catatan, keluar)
- [x] Perbarui `lib/pages/login_page.dart` & `lib/pages/register_page.dart` (adaptif dark mode, validasi, loading state)

## P5 - Testing, Analyze, Signing & Dokumentasi
- [x] Tulis min. 8 unit test di `test/unit/` (13 unit test: model, api service, provider)
- [x] Tulis min. 4 widget test di `test/widget_test.dart` (4 widget test)
- [x] Tulis 1 integration test di `integration_test/app_test.dart`
- [x] Konfigurasi signing release di `android/app/build.gradle.kts` (membaca `key.properties` jika ada, tanpa membuat keystore asli)
- [x] Perbarui `README.md` (anggota, fitur, cara menjalankan, endpoint, struktur Firestore & SQLite)
- [x] Jalankan `flutter analyze` (0 error) dan `flutter test` (17/17 lulus)

## P6 - Fitur Tambahan (Opsional)
- [x] Penyesuaian porsi (serving multiplier 1x–6x) di `DetailPage`
- [x] Terjemahan otomatis isi resep Inggris → Indonesia on-device menggunakan `google_mlkit_translation` + kamus takaran + cache SQLite (`translated_json`, migrasi DB v2) + tombol "Lihat asli / Terjemahkan" di `DetailPage`
- [x] 5 resep lokal anak kos berbahasa Indonesia (`assets/data/resep_kos.json`, `LocalRecipeService`) di section Beranda "Resep Anak Kos" & pencarian Jelajah (tersedia offline)
- [x] Tambah 2 unit test baru (`local_recipe_service_test.dart` dan `translation_service_test.dart`)

## P7 - Perbaikan Estimasi Biaya, Placeholder Gambar & Status Terjemahan
- [x] Hapus field/tampilan estimasi biaya untuk semua resep TheMealDB; pertahankan nilai perkiraan berbeda per bahan hanya untuk 5 resep lokal dengan label "Perkiraan"
- [x] Tambah `lib/widgets/recipe_placeholder.dart` (gradien oranye ke kuning, emoji makanan sesuai kata kunci, dan nama resep) pada `RecipeCard`, carousel Beranda, `DetailPage` (`SliverAppBar`), dan `FavoritePage`
- [x] Perbarui `TranslationService` & `DetailPage`: status "Mengunduh model terjemahan...", tombol "Lihat asli / Terjemahkan", dan pesan fallback "Terjemahan belum tersedia, menampilkan teks asli" tanpa gagal diam-diam

## P8 - Foto Asli Resep Lokal, Estimasi Realistis & Lokalisasi Indonesia Penuh
- [x] Daftarkan `assets/images/resep/` di `pubspec.yaml` dan isi `thumbnail` 5 resep lokal (`01.jpg`–`05.jpg`), tampilkan via `RecipeImage` (`Image.asset` untuk `assets/`, `CachedNetworkImage` untuk `http`, fallback `RecipePlaceholder` jika gagal)
- [x] Hapus waktu seragam; isi `waktuMenit` realistis (15, 10, 10, 15, 20 menit) dan hitung total biaya dari `harga` tiap bahan di `resep_kos.json` (`Perkiraan Rp X / porsi`); resep TheMealDB tidak menampilkan biaya dan hanya menampilkan waktu bila tersedia
- [x] Buat kamus statis `lib/core/id_labels.dart` untuk kategori dan area TheMealDB (tetap kirim nilai asli Inggris ke API), perluas ML Kit ke judul resep dengan cache SQLite (`title_translations` DB v3), dan terjemahkan seluruh string antarmuka ke Bahasa Indonesia
- [ ] Jalankan `flutter analyze` & `flutter test` di terminal lokal (macet/terhenti di environment sandbox)
