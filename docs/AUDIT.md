# Audit Proyek DapurKos

Tanggal Audit: 2026-12-20
Status Awal: Proyek Flutter dasar dengan 6 halaman UI statis, 2 `ChangeNotifier` lokal (hardcoded), dan 1 widget test dasar.

## 1. Tabel Kepatuhan Persyaratan Wajib

| No | Persyaratan Wajib | Status | File Bukti & Catatan |
|----|-------------------|--------|----------------------|
| 1 | Minimal 6 halaman, `Navigator` + `BottomNavigationBar`, passing object `Recipe` | SEBAGIAN | Ada `login_page.dart`, `register_page.dart`, `home_page.dart`, `detail_page.dart`, `favorite_page.dart`, `profile_page.dart`. Belum ada halaman Jelajah terpisah, halaman Lihat Semua, dan halaman Catatan Modifikasi CRUD terpisah. |
| 2 | Minimal 2 `ChangeNotifier`, `MultiProvider` di atas `MaterialApp`, `watch`/`read`/`select`/`Consumer`/`Selector` | SEBAGIAN | Ada `AuthProvider` dan `RecipeProvider` di `main.dart`, namun `main.dart` menggunakan `ThemeData` inline (tidak memakai `AppTheme` di `lib/theme/app_theme.dart`) dan belum ada `ThemeMode` provider/selector, serta belum memakai `select`/`Selector`/`Consumer` secara optimal. |
| 3 | Service API terpisah (TheMealDB 8 endpoint), model `fromJson`/`toJson`, POST JSONPlaceholder, timeout 10s, `FutureBuilder` 4 kondisi | BELUM | `Recipe` (`lib/models/recipe_model.dart`) sudah punya `fromJson`/`toJson`/`toMap`/`fromMap`, tetapi `lib/services/meal_api_service.dart` belum ada, POST ulasan belum ada, dan `FutureBuilder` belum diterapkan. |
| 4 | `shared_preferences` min. 2 preferensi (tema, riwayat pencarian), SQLite min. 2 tabel (`favorites`, `search_cache`, `notes`) CRUD parameterized + `sync_status` | BELUM | Package `sqflite` dan `shared_preferences` sudah ada di `pubspec.yaml`, tetapi `lib/storage/local_storage_service.dart` belum dibuat. |
| 5 | Offline-first: favorit & cache tampil offline, auto-sync ke Firestore saat online (`connectivity_plus`), indikator offline & banner "Menyinkronkan" | BELUM | Belum ada `connectivity_plus` di `pubspec.yaml` dan belum ada logika offline-first maupun banner sinkronisasi. |
| 6 | Firebase: Auth email/password + `AuthGate`, Firestore `users/{uid}/favorites` & `notes` (`StreamBuilder`), `firestore.rules`, FCM (Android 13+, token, foreground/background/terminated) | BELUM | Package Firebase sudah ada di `pubspec.yaml` dan `firebase_options.dart` tersedia, namun `lib/auth_gate.dart`, `lib/services/firebase_service.dart`, dan `firestore.rules` belum ada. `AuthProvider` masih mock lokal. |
| 7 | Test: min. 8 unit test, 4 widget test, 1 integration test, `flutter analyze` bersih | SEBAGIAN | Baru ada 1 widget test (`test/widget_test.dart`) yang menguji flow mock lama. Unit test & integration test belum ada. |
| 8 | Build: nama "DapurKos", ikon adaptive, splash (Android 12 & dark), versi `1.0.0+1`, release signing via `key.properties` | SEBAGIAN | Versi sudah `1.0.0+1` (`pubspec.yaml`). Nama di `AndroidManifest.xml` masih `dapur_kos`. Ikon (`assets/app_icon.png`) dan splash (`assets/splash_logo.png`) belum di-generate ke Android, dan `build.gradle.kts` masih pakai debug signing untuk release. |

## 2. Daftar Masalah UI/UX & Bug yang Ditemukan

1. **Tema tidak terhubung**: `lib/main.dart` mendefinisikan `ThemeData` sendiri alih-alih memakai `AppTheme.lightTheme` dan `AppTheme.darkTheme` dari `lib/theme/app_theme.dart`. Dark mode tidak aktif.
2. **Warna hardcoded di UI**: `home_page.dart`, `detail_page.dart`, `favorite_page.dart`, `profile_page.dart`, `login_page.dart`, `register_page.dart`, dan `recipe_card.dart` memakai `AppColors.background`, `AppColors.surface`, `AppColors.textPrimary` secara statis (tidak adaptif dark mode seperti `AppColors.bgOf(context)`).
3. **Nama & identitas**: `AndroidManifest.xml` masih `android:label="dapur_kos"`. Ikon aplikasi masih default Flutter.
4. **Katalog terbatas**: `RecipeProvider` hanya berisi 3 resep hardcoded tanpa koneksi API TheMealDB.
5. **Tidak ada shimmer, empty/error state berilustrasi dengan tombol "Coba lagi"**, belum ada `Hero` transition di kartu ke detail, dan belum ada `SliverAppBar` di `DetailPage`.
6. **Tidak ada fitur Jelajah (filter kategori & area, riwayat pencarian, debounce), Bagikan resep, Ulasan POST, dan halaman Catatan Modifikasi CRUD**.
