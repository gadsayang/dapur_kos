# DapurKos

Aplikasi katalog resep hemat dan praktis untuk mahasiswa kos berbasis Flutter, Provider, SQLite (offline-first), TheMealDB API, dan Firebase (Auth, Cloud Firestore, Cloud Messaging).

## Anggota Kelompok (Kelas IK24-B)
- **Gad** (`gadsayang`, NIM: `241011015`) — Tampilan (UI), navigasi, data resep API (TheMealDB & JSONPlaceholder), terjemahan, dan video demo.
- **Abrar Basri** (`abrar518`, NIM: `241011048`) — Login & autentikasi, integrasi Firebase (Auth, Cloud Firestore, Security Rules, FCM), serta build APK/AAB release.
- **Razul Makkalif Rivai** (`razulmakkalif-commits`, NIM: `241011046`) — Data offline (SQLite & `shared_preferences`), unit/widget test, integration test, dan profiling DevTools.
laporan dikerjakan bersama

## Fitur Utama
- **Autentikasi & Sesi Persisten**: Login/Register email & password via Firebase Auth + `AuthGate`.
- **Beranda Dinamis**: Resep Hari Ini (`random.php`), Carousel Kategori, Khas Indonesia, Hemat & Cepat, dan Populer, lengkap dengan halaman **Lihat Semua**.
- **Jelajah Resep**: Pencarian dengan *debounce*, chip filter kategori & asal masakan (*area*), serta riwayat pencarian tersimpan di `shared_preferences`.
- **Detail Resep Kaya**: `SliverAppBar` + animasi `Hero`, checklist bahan, **penyesuaian porsi (1x–6x)**, **terjemahan otomatis judul, bahan, dan langkah Inggris → Indonesia on-device via Google ML Kit Translation** (dengan kamus takaran, kamus statis kategori/area `IdLabels`, serta tombol "Lihat asli / Terjemahkan"), langkah memasak bernomor, tombol favorit, bagikan resep, catatan modifikasi pribadi, dan kirim ulasan (`POST` JSONPlaceholder).
- **Resep Lokal Anak Kos (Offline)**: 5 resep hemat berbahasa Indonesia (`assets/data/resep_kos.json`) lengkap dengan foto asli (`assets/images/resep/01.jpg`–`05.jpg`), estimasi waktu realistis (`waktuMenit`), dan perkiraan biaya otomatis dari harga tiap bahan (`Perkiraan Rp X / porsi`), tampil di Beranda ("Resep Anak Kos") dan pencarian Jelajah tanpa bergantung koneksi internet.
- **Offline-First & Auto-Sync**: Favorit, cache pencarian terakhir, dan catatan modifikasi tersimpan di SQLite dan otomatis tersinkronkan ke Firestore saat online (`connectivity_plus`), lengkap dengan banner status offline & sinkronisasi.
- **Catatan Modifikasi (CRUD)**: Kelola catatan modifikasi resep dengan status `Pending`/`Synced`.
- **Tema Terang & Gelap**: Material 3 dengan warna oranye hangat `#E65100`, aksen kuning `#F5B800`, dan merah `#D32F2F`, serta ikon adaptif dan splash screen Android 12.
- **Notifikasi FCM**: Dukungan izin notifikasi Android 13+, penyimpanan token ke `users/{uid}`, serta penanganan foreground (`flutter_local_notifications`), background, dan terminated.

## Cara Menjalankan
1. Pastikan Flutter SDK stable terpasang.
2. Jalankan `flutter pub get`.
3. Pastikan `android/app/google-services.json` dan `lib/firebase_options.dart` sudah terkonfigurasi.
4. Jalankan aplikasi:
   ```bash
   flutter run
   ```
5. Jalankan analisis & pengujian:
   ```bash
   flutter analyze
   flutter test
   ```
6. Bangun rilis Android (APK & AAB) setelah `android/key.properties` terkonfigurasi lokal:
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```
7. Deploy Security Rules Firestore:
   ```bash
   firebase deploy --only firestore:rules
   ```

## Daftar Endpoint API
- **TheMealDB** (`https://www.themealdb.com/api/json/v1/1`):
  - `search.php?s={query}` — Pencarian resep
  - `lookup.php?i={id}` — Detail resep lengkap
  - `filter.php?c={category}` — Filter berdasarkan kategori
  - `filter.php?a={area}` — Filter berdasarkan asal masakan
  - `filter.php?i={ingredient}` — Filter berdasarkan bahan
  - `categories.php` — Daftar kategori resep
  - `list.php?a=list` — Daftar asal masakan
  - `random.php` — Resep acak hari ini
- **JSONPlaceholder** (`https://jsonplaceholder.typicode.com/posts`):
  - `POST /posts` — Mengirim ulasan resep

## Struktur Database
### Cloud Firestore
- `users/{uid}`: `{ displayName, email, fcmToken, updatedAt }`
- `users/{uid}/favorites/{recipeId}`: `{ id, name, category, area, instructions, thumbnail, youtubeUrl, ingredients, personalNote, updatedAt, cookTime, estimatedCost, tags }`
- `users/{uid}/notes/{noteId}`: `{ id, recipeId, recipeName, content, updatedAt }`

### SQLite (`dapur_kos.db`)
- `favorites`: `id (PK), name, category, area, instructions, thumbnail, youtube_url, ingredients, personal_note, updated_at, sync_status, translated_json, cook_time, estimated_cost`
- `search_cache`: `cache_key (PK), query, payload, updated_at`
- `notes`: `id (PK), recipe_id, recipe_name, content, updated_at, sync_status`
- `recipe_translations`: `recipe_id (PK), translated_json, updated_at`
- `title_translations`: `recipe_id (PK), translated_name, updated_at`

## Sumber Resep Lokal & Terjemahan
- **Resep Lokal Anak Kos**: Disusun manual dalam bahasa Indonesia pada `assets/data/resep_kos.json` (5 menu hemat kos: Nasi Goreng Telur, Mi Instan Telur Sayur, Tumis Kangkung, Orak-Arik Tempe, dan Telur Balado).
- **Terjemahan Resep**: Menggunakan `google_mlkit_translation` (on-device ML Kit, model `en` → `id`, tanpa API key) serta kamus konversi satuan masak ke bahasa Indonesia dan penyimpanan cache ke SQLite.
