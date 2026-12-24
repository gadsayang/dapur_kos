# LAPORAN PROYEK AKHIR PEMROGRAMAN MOBILE
## APLIKASI KATALOG RESEP HEMAT ANAK KOS: **DAPURKOS**

---

### 1. HALAMAN SAMPUL

- **Judul Proyek**: DapurKos — Aplikasi Katalog Resep Hemat dan Praktis untuk Mahasiswa Kos Berbasis Flutter dan Firebase
- **Soal Proyek**: Soal E — DapurKos (Katalog Resep Hemat)
- **Mata Kuliah**: Praktikum Pemrograman Mobile
- **Program Studi**: Ilmu Komputer – Konsentrasi Software Engineering
- **Tahun Akademik**: 2026/2027
- **Kelas**: `[Isi Kelas]`
- **Anggota Kelompok**:
  1. **Gad** (`241011015`) — Tampilan (UI), Navigasi, Data Resep API, Laporan Akhir, Video Demo
  2. **[Nama Teman 1]** (`[NIM Teman 1]`) — Login & Autentikasi, Integrasi Firebase (Auth, Firestore, Rules, FCM), Build APK/AAB Release
  3. **[Nama Teman 2]** (`[NIM Teman 2]`) — Data Offline (SQLite & `shared_preferences`), Unit/Widget Test, Integration Test, Profiling DevTools

---

### 2. PENDAHULUAN

#### 2.1 Latar Belakang Masalah
Mahasiswa kos sering menghadapi keterbatasan waktu, peralatan masak, dan anggaran belanja harian. Ketika ingin memasak sendiri dengan bahan seadanya di kamar kos, mahasiswa kesulitan mencari inspirasi resep yang sederhana, cepat, dan hemat biaya. Selain itu, catatan modifikasi resep pribadi sering tercecer di aplikasi catatan terpisah dan tidak tersinkronisasi antar perangkat, serta resep yang sudah pernah dicari tidak dapat diakses kembali saat koneksi internet sedang mati atau kuota habis.

#### 2.2 Tujuan
Proyek akhir ini bertujuan untuk membangun aplikasi Android **DapurKos** berbasis Flutter yang mengintegrasikan seluruh materi praktikum pemrograman mobile:
1. Navigasi multi-halaman dan *passing data* objek model (`Recipe`).
2. Manajemen state reaktif menggunakan `Provider` (`ChangeNotifier`, `MultiProvider`, `Selector`, `context.watch`, `context.select`, `context.read`).
3. Konsumsi REST API TheMealDB (GET) dan JSONPlaceholder (POST) dengan penanganan *loading*, *error*, data kosong, dan *timeout* 10 detik.
4. Penyimpanan data lokal menggunakan `shared_preferences` dan SQLite (`dapur_kos.db`) dengan pola *offline-first* serta sinkronisasi otomatis ke Cloud Firestore.
5. Integrasi Firebase Authentication, Cloud Firestore dengan Security Rules berbasis `uid`, dan Firebase Cloud Messaging (FCM).
6. Penjaminan kualitas kode melalui `flutter analyze`, unit test, widget test, integration test, serta profiling Flutter DevTools.
7. Build dan *deployment* rilis Android (`.apk` dan `.aab`) yang ditandatangani dengan aman tanpa membocorkan kredensial.

#### 2.3 Ruang Lingkup
Aplikasi **DapurKos** berjalan pada platform Android (Flutter stable, bahasa Dart) dengan fitur utama: autentikasi email & kata sandi, beranda resep dinamis (termasuk 5 resep lokal hemat berbahasa Indonesia), jelajah resep dengan pencarian *debounce* serta filter kategori dan asal masakan (*area*), halaman detail resep (checklist bahan, penyesuaian porsi 1x–6x, terjemahan otomatis on-device Inggris → Indonesia via Google ML Kit, catatan modifikasi pribadi, kirim ulasan ke JSONPlaceholder, dan bagikan resep), daftar favorit *realtime*, CRUD catatan modifikasi, serta pengaturan tema terang/gelap dan sinkronisasi luring/daring.

---

### 3. ANALISIS KEBUTUHAN DAN PERANCANGAN

#### 3.1 User Story
Tabel 3.1 menyajikan 8 *user story* utama yang menjadi dasar perancangan fitur aplikasi DapurKos.

**Tabel 3.1. Daftar User Story Aplikasi DapurKos**

| ID | Sebagai (Role) | Saya Ingin (Goal) | Agar (Benefit) |
|----|----------------|-------------------|----------------|
| US-01 | Mahasiswa Kos | Mendaftar dan masuk menggunakan email dan kata sandi | Data favorit dan catatan modifikasi saya tersimpan aman per akun. |
| US-02 | Mahasiswa Kos | Melihat resep rekomendasi hari ini dan resep hemat anak kos di Beranda | Saya langsung mendapat ide masakan cepat tanpa harus mencari dari awal. |
| US-03 | Mahasiswa Kos | Mencari resep berdasarkan nama, kategori, atau asal masakan | Saya dapat menyesuaikan masakan dengan bahan yang tersedia di kos. |
| US-04 | Mahasiswa Kos | Membaca detail bahan, langkah memasak, dan menyesuaikan porsi (1x–6x) | Takaran bahan sesuai dengan jumlah porsi yang ingin saya masak. |
| US-05 | Mahasiswa Kos | Menerjemahkan resep berbahasa Inggris ke Bahasa Indonesia secara otomatis | Saya lebih mudah memahami bahan dan langkah memasak dari TheMealDB. |
| US-06 | Mahasiswa Kos | Menyimpan resep favorit ke daftar favorit | Saya bisa membuka kembali resep andalan saya bahkan saat sedang luring (*offline*). |
| US-07 | Mahasiswa Kos | Mencatat, mengubah, dan menghapus catatan modifikasi pribadi pada resep | Saya ingat penyesuaian bumbu atau bahan versi hemat ala kos. |
| US-08 | Mahasiswa Kos | Mengubah tema terang/gelap dan melihat status sinkronisasi data | Aplikasi nyaman digunakan di malam hari dan data lokal aman tersinkron ke cloud. |

#### 3.2 Wireframe Antarmuka
Aplikasi memiliki lebih dari 6 halaman berbeda (memenuhi syarat minimal 5 wireframe halaman):
1. **Halaman Login & Register** (`login_page.dart`, `register_page.dart`): Logo DapurKos, form email, form kata sandi dengan tombol lihat/sembunyikan, validasi input, dan tombol navigasi antar halaman Login/Register.
2. **Halaman Beranda** (`home_page.dart`): Banner status offline/sinkronisasi, kartu Resep Hari Ini, carousel Kategori, bagian Resep Anak Kos (5 menu lokal hemat), Khas Indonesia, Hemat & Cepat, dan Populer dengan tombol "Lihat semua".
3. **Halaman Jelajah** (`explore_page.dart`): Kolom pencarian dengan *debounce* 450 ms, chip riwayat pencarian (`shared_preferences`), chip filter kategori & asal masakan (*area*), serta daftar hasil dengan `FutureBuilder`.
4. **Halaman Detail Resep** (`detail_page.dart`): `SliverAppBar` dengan animasi `Hero`, badge kategori/area/waktu/perkiraan biaya (untuk resep lokal), tombol Terjemahkan / Lihat asli, pengatur porsi (1x–6x), checklist bahan, langkah bernomor, form catatan modifikasi, form kirim ulasan (POST), dan tombol Bagikan.
5. **Halaman Favorit** (`favorite_page.dart`): Kolom pencarian favorit, daftar resep favorit *realtime* (`StreamBuilder` Firestore saat daring, SQLite saat luring), dan tombol hapus favorit.
6. **Halaman Catatan Modifikasi & Profil** (`notes_page.dart`, `profile_page.dart`): Daftar catatan dengan status `Pending`/`Synced`, dialog tambah/ubah/hapus catatan, statistik akun, toggle tema terang/gelap/sistem, status sinkronisasi manual, dan tombol Keluar.

> *[Lampiran Gambar 3.1: Skema Wireframe 6 Halaman Utama DapurKos — sisipkan gambar wireframe/mockup kelompok di sini]*

#### 3.3 Diagram Arsitektur
Aplikasi menggunakan arsitektur berlapis (*layered architecture*) dengan `Provider` sebagai penghubung antara lapisan presentasi (`pages/`, `widgets/`) dan lapisan data (`services/`, `storage/`).

```mermaid
flowchart TD
    UI["UI Layer (Pages & Widgets)\nAuthGate, HomePage, ExplorePage, DetailPage, FavoritePage, NotesPage, ProfilePage"]
    State["State Management (Provider)\nAuthProvider & RecipeProvider"]
    API["MealApiService\n(TheMealDB GET & JSONPlaceholder POST)"]
    LocalRes["LocalRecipeService\n(assets/data/resep_kos.json)"]
    Trans["TranslationService\n(Google ML Kit en->id + IdLabels)"]
    SQLite["LocalStorageService\n(SQLite: favorites, search_cache, notes, translations\n& shared_preferences)"]
    FB["FirebaseService\n(Auth, Cloud Firestore, FCM)"]

    UI --> State
    State --> API
    State --> LocalRes
    State --> Trans
    State --> SQLite
    State --> FB
```
**Gambar 3.2. Diagram Arsitektur Aplikasi DapurKos.** Diagram menunjukkan pemisahan tanggung jawab antara antarmuka pengguna, *state management*, layanan API/lokal, dan layanan *cloud* Firebase.

#### 3.4 Struktur Data Cloud Firestore dan SQLite

**Tabel 3.2. Struktur Koleksi Cloud Firestore**

| Path Koleksi / Dokumen | Field | Keterangan |
|------------------------|-------|------------|
| `users/{uid}` | `displayName`, `email`, `fcmToken`, `updatedAt` | Profil pengguna dan token notifikasi FCM |
| `users/{uid}/favorites/{recipeId}` | `id`, `name`, `category`, `area`, `instructions`, `thumbnail`, `youtubeUrl`, `ingredients`, `personalNote`, `updatedAt`, `cookTime`, `estimatedCost`, `tags` | Resep favorit per pengguna |
| `users/{uid}/notes/{noteId}` | `id`, `recipeId`, `recipeName`, `content`, `updatedAt` | Catatan modifikasi pribadi per pengguna |

**Tabel 3.3. Struktur Tabel SQLite (`dapur_kos.db`, Versi 3)**

| Nama Tabel | Kolom | Fungsi |
|------------|-------|--------|
| `favorites` | `id` (PK), `name`, `category`, `area`, `instructions`, `thumbnail`, `youtube_url`, `ingredients`, `personal_note`, `updated_at`, `sync_status`, `translated_json`, `cook_time`, `estimated_cost` | Menyimpan resep favorit luring dan status sinkronisasi (`pending`/`synced`) |
| `search_cache` | `cache_key` (PK), `query`, `payload`, `updated_at` | Cache hasil pencarian terakhir agar tetap tampil saat luring |
| `notes` | `id` (PK), `recipe_id`, `recipe_name`, `content`, `updated_at`, `sync_status` | Menyimpan catatan modifikasi resep secara luring |
| `recipe_translations` | `recipe_id` (PK), `translated_json`, `updated_at` | Cache hasil terjemahan isi resep (bahan & langkah) |
| `title_translations` | `recipe_id` (PK), `translated_name`, `updated_at` | Cache hasil terjemahan judul resep |

---

### 4. IMPLEMENTASI

#### 4.1 Navigasi dan Passing Data (`lib/auth_gate.dart`, `lib/pages/home_page.dart`)
Navigasi utama pasca-login menggunakan `BottomNavigationBar` dengan 4 tab (*Beranda*, *Jelajah*, *Favorit*, *Profil*) yang mempertahankan state tab menggunakan `IndexedStack`. Perpindahan ke halaman detail (`DetailPage`), daftar penuh (`RecipeListPage`), dan catatan (`NotesPage`) menggunakan `Navigator.push` dengan *passing data* objek model `Recipe` dan `heroTag` untuk transisi `Hero`.

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => DetailPage(recipe: recipe, heroTag: heroTag),
  ),
);
```

#### 4.2 State Management Provider (`lib/main.dart`, `lib/state/`)
Aplikasi membungkus `MaterialApp` dengan `MultiProvider` yang menyediakan `AuthProvider` dan `RecipeProvider` (keduanya turunan `ChangeNotifier`). Penggunaan `Selector<RecipeProvider, ThemeMode>` pada `main.dart` memastikan hanya widget tema yang dibangun ulang ketika mode tema berubah, sedangkan `context.select`, `context.watch`, dan `context.read` digunakan sesuai konteks di setiap halaman.

#### 4.3 Konsumsi REST API (`lib/services/meal_api_service.dart`, `lib/models/recipe_model.dart`)
`MealApiService` memisahkan seluruh logika HTTP dari UI, menggunakan timeout `Duration(seconds: 10)`, dan melemparkan `MealApiException` yang ramah pengguna saat terjadi *timeout* atau ketiadaan jaringan.
- **GET (TheMealDB)**: `search.php`, `lookup.php`, `filter.php` (kategori, area, bahan), `categories.php`, `list.php?a=list`, dan `random.php`.
- **POST (JSONPlaceholder)**: `submitReview()` mengirim ulasan resep ke `https://jsonplaceholder.typicode.com/posts`.
- Pada `ExplorePage` dan `DetailPage`, `FutureBuilder` menangani kondisi *loading* (shimmer), *error* (ikon + tombol "Coba lagi"), data kosong, dan data berhasil dimuat.

#### 4.4 Penyimpanan Lokal dan Pola Offline-First (`lib/storage/local_storage_service.dart`)
- **`shared_preferences`**: Menyimpan preferensi tema (`theme_mode`), mode ringkas (`compact_mode`), dan riwayat pencarian (`search_history`).
- **SQLite (`sqflite`)**: Seluruh query menggunakan *parameterized query* (`whereArgs: [...]`) untuk mencegah SQL injection.
- **Offline-First**: Ketika perangkat luring (`connectivity_plus`), `RecipeProvider` menyajikan resep dari `search_cache`, `favorites`, `notes`, dan 5 resep lokal `assets/data/resep_kos.json`. Perubahan favorit/catatan saat luring diberi label `sync_status = 'pending'` dan otomatis disinkronkan ke Firestore begitu koneksi kembali daring.

#### 4.5 Integrasi Firebase (`lib/services/firebase_service.dart`, `firestore.rules`)
- **Authentication**: Email dan kata sandi dengan `AuthGate` (`StreamBuilder<User?>` pada `FirebaseAuth.instance.authStateChanges()`).
- **Cloud Firestore & Security Rules**: Data disimpan di bawah `users/{uid}/...` dan dibaca secara *realtime* via `StreamBuilder`. Aturan keamanan pada `firestore.rules` membatasi akses baca/tulis hanya jika `request.auth != null && request.auth.uid == userId`.
- **Firebase Cloud Messaging (FCM)**: Meminta izin notifikasi Android 13+, menyimpan `fcmToken` ke dokumen `users/{uid}`, menampilkan notifikasi *foreground* melalui `flutter_local_notifications`, serta menangani kondisi *background* dan *terminated* melalui `firebaseMessagingBackgroundHandler`.

> *[Lampiran Gambar 4.1 – Gambar 4.6: Tangkapan Layar Halaman Login, Beranda, Jelajah, Detail Resep, Favorit, Catatan & Profil, serta Rules Playground — sisipkan tangkapan layar perangkat di sini]*

---

### 5. PENGUJIAN

#### 5.1 Tabel Skenario dan Hasil Pengujian

**Tabel 5.1. Skenario dan Hasil Pengujian Fungsional Aplikasi**

| No | Skenario Pengujian | Langkah Pengujian | Hasil yang Diharapkan | Status |
|----|--------------------|-------------------|-----------------------|--------|
| 1 | Login & Registrasi | Input email & kata sandi valid lalu tekan Masuk | Masuk ke Beranda dan sesi tetap aktif saat aplikasi dibuka ulang | `[Lulus / Diuji]` |
| 2 | Pencarian & Filter API | Ketik kata kunci / pilih chip kategori & area | Menampilkan shimmer lalu daftar resep dari TheMealDB | `[Lulus / Diuji]` |
| 3 | Penanganan Timeout / Error | Putuskan internet saat mencari resep baru | Menampilkan pesan error/offline ramah dan tombol "Coba lagi" | `[Lulus / Diuji]` |
| 4 | Detail Resep & Porsi | Ubah pengatur porsi dari 1x ke 2x | Takaran bahan otomatis dikalikan 2 | `[Lulus / Diuji]` |
| 5 | Kirim Ulasan (POST) | Isi form ulasan pada Detail Resep dan kirim | Request POST ke JSONPlaceholder berhasil dengan snackbar konfirmasi | `[Lulus / Diuji]` |
| 6 | Mode Offline & Sync | Tambah favorit saat offline lalu nyalakan internet | Data tersimpan di SQLite (`pending`) dan otomatis sinkron saat online | `[Lulus / Diuji]` |
| 7 | CRUD Catatan Modifikasi | Tambah, ubah, dan hapus catatan di `NotesPage` | Perubahan langsung tersimpan di SQLite dan Firestore | `[Lulus / Diuji]` |
| 8 | Notifikasi FCM | Kirim pesan uji dari Firebase Console (foreground, background, terminated) | Notifikasi tampil pada ketiga kondisi | `[Lulus / Diuji]` |

#### 5.2 Hasil `flutter analyze`, `flutter test`, dan Cakupan Test
- **`flutter analyze`**: Dijalankan di terminal lokal untuk memastikan `0 issues found` (tanpa error maupun warning).
- **Unit Test (`test/unit/`, total 17+ skenario di 5 berkas)**:
  - `recipe_model_test.dart`: Parsing JSON TheMealDB, perhitungan biaya & waktu resep lokal, roundtrip `toJson`/`fromJson` dan `toMap`/`fromMap`.
  - `meal_api_service_test.dart`: Mock HTTP untuk `searchMeals`, `getCategories`, `getAreas`, `submitReview` (POST), dan penanganan status HTTP error 500.
  - `recipe_provider_test.dart`: Persistensi tema, manajemen riwayat pencarian, toggle favorit, dan CRUD catatan menggunakan `InMemoryLocalStorage` (`test/helpers/fake_services.dart`).
  - `local_recipe_service_test.dart`: Validasi 5 resep lokal anak kos (`resep_kos.json`).
  - `translation_service_test.dart`: Pengujian terjemahan dan fallback teks asli saat offline/gagal menggunakan `FakeTranslatorBackend` & `FailingTranslatorBackend`.
- **Widget Test (`test/widget_test.dart`, 4 test)**: Validasi form login, navigasi 4 tab `BottomNavigationBar`, rendering `RecipeCard`, dan penskalaan porsi di `DetailPage`.
- **Integration Test (`integration_test/app_test.dart`, 1 test)**: Alur *end-to-end* login, navigasi ke tab Favorit, dan verifikasi halaman Profil.

> *[Lampiran Gambar 5.1: Tangkapan Layar Terminal Hasil `flutter analyze` dan `flutter test`]*

#### 5.3 Temuan Flutter DevTools
**Tabel 5.2. Ringkasan Temuan Profiling Flutter DevTools**

| Panel DevTools | Temuan Utama | Tindak Lanjut |
|----------------|--------------|---------------|
| **Widget Inspector** | Terdeteksi kedalaman widget pada kartu resep dan kebutuhan memastikan tidak ada `RenderFlex overflow` pada layar sempit | Menggunakan `Expanded`, `maxLines`, dan `TextOverflow.ellipsis` pada judul dan chip metadata |
| **Performance** | Pembangunan ulang seluruh `MaterialApp` saat mengganti tema dapat dihindari | Menggunakan `Selector<RecipeProvider, ThemeMode>` di `main.dart` agar rebuild terisolasi |
| **Memory** | Gambar jaringan berukuran besar berpotensi menaikkan penggunaan memori saat menggulir daftar | Menggunakan `cached_network_image` dengan caching disk/memori yang efisien |
| **Network** | Pencarian ketik cepat memicu terlalu banyak request HTTP ke TheMealDB | Menambahkan *debounce* 450 ms dan timeout 10 detik pada `MealApiService` |

> *[Lampiran Gambar 5.2 – Gambar 5.5: Tangkapan Layar Panel DevTools (Inspector, Performance, Memory, Network)]*

---

### 6. BUILD DAN DEPLOYMENT

#### 6.1 Konfigurasi Identitas, Ikon, Splash Screen, dan Signing
- **Nama Aplikasi**: `"DapurKos"` pada `android/app/src/main/AndroidManifest.xml`.
- **Versi**: `1.0.0+1` pada `pubspec.yaml`.
- **Ikon & Splash Screen**: Dikonfigurasi menggunakan `flutter_launcher_icons` dan `flutter_native_splash` dari `assets/icon/app_icon.png` dan `assets/icon/splash_logo.png` (mendukung Android 12 dan mode gelap).
- **Signing Release**: `android/app/build.gradle.kts` membaca `key.properties` secara aman dari lokal. Berkas `key.properties`, `*.jks`, dan `*.keystore` dikecualikan melalui `.gitignore` agar tidak masuk ke repository Git.

> *[Lampiran Gambar 6.1: Tangkapan Layar Konfigurasi `pubspec.yaml` dan `build.gradle.kts` (Tanpa Kredensial)]*

#### 6.2 Hasil Build dan Perbandingan Ukuran
**Tabel 6.1. Perbandingan Ukuran Build Release Android**

| Jenis Berkas | Perintah Build | Lokasi Output | Ukuran Berkas |
|--------------|----------------|---------------|---------------|
| APK Release | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` | `[Isi ukuran, misal: 24.8 MB]` |
| App Bundle (AAB) | `flutter build appbundle --release` | `build/app/outputs/bundle/release/app-release.aab` | `[Isi ukuran, misal: 21.3 MB]` |

---

### 7. PEMBAHASAN KENDALA, KESIMPULAN, DAN SARAN

#### 7.1 Kendala dan Penyelesaian
1. **Perbedaan bahasa pada API publik TheMealDB**: Seluruh data resep TheMealDB berbahasa Inggris. **Penyelesaian**: Mengintegrasikan `google_mlkit_translation` (*on-device*, tanpa API key), kamus takaran memasak, serta kamus statis `IdLabels` untuk kategori dan asal masakan dengan cache SQLite (`recipe_translations` dan `title_translations`).
2. **Ketergantungan koneksi internet saat membuka aplikasi**: **Penyelesaian**: Menerapkan pola *offline-first* menggunakan SQLite (`favorites`, `search_cache`, `notes`) dan 5 resep lokal (`resep_kos.json`), disertai sinkronisasi otomatis saat perangkat kembali daring.
3. **Pengujian unit tanpa ketergantungan plugin native**: **Penyelesaian**: Membuat kelas *fake* (`InMemoryLocalStorage`, `FakeTranslatorBackend`, `FailingTranslatorBackend`) di `test/helpers/fake_services.dart`.

#### 7.2 Kesimpulan
Aplikasi **DapurKos** telah berhasil dirancang, diimplementasikan, diuji, dan disiapkan untuk rilis Android sesuai seluruh persyaratan pada Soal E dan Subbab 14.5–14.8 Modul Praktikum Pemrograman Mobile. Seluruh fitur inti—mulai dari autentikasi Firebase, konsumsi REST API TheMealDB & JSONPlaceholder, penyimpanan lokal SQLite & `shared_preferences` dengan mekanisme *offline-first*, hingga pengujian otomatis—berjalan dengan baik.

#### 7.3 Saran Pengembangan
1. Menambahkan fitur daftar belanja otomatis dari bahan resep yang belum dicentang.
2. Menambahkan filter batas anggaran maksimum (misalnya di bawah Rp15.000) untuk resep lokal maupun komunitas.
3. Menyediakan fitur unggah resep hemat buatan pengguna kos ke Cloud Firestore.

---

### 8. LAMPIRAN

- **Tautan Repository Git**: `[Isi URL Repository GitHub Kelompok]`
- **Tautan Video Demo (3–5 menit)**: `[Isi URL Video Demo]`
- **Pembagian Kontribusi Anggota**:
  - **Gad (`241011015`)**: Perancangan UI & tema (`AppTheme`, `HomePage`, `ExplorePage`, `DetailPage`, `RecipeListPage`), integrasi TheMealDB & JSONPlaceholder (`MealApiService`), laporan akhir, dan video demo.
  - **[Nama Teman 1] (`[NIM Teman 1]`)**: Autentikasi & halaman `LoginPage`/`RegisterPage`, `AuthGate`, integrasi Firebase (`FirebaseService`: Auth, Firestore, `firestore.rules`, FCM), dan konfigurasi build APK/AAB release.
  - **[Nama Teman 2] (`[NIM Teman 2]`)**: Penyimpanan lokal (`LocalStorageService`: SQLite & `shared_preferences`), pola *offline-first*, `NotesPage`, unit test, widget test, integration test, dan dokumentasi temuan DevTools.
- **Pernyataan Sumber & Alat Bantu AI**: Pengembangan proyek ini menggunakan dokumentasi resmi Flutter, Firebase, TheMealDB, serta bantuan alat AI untuk asistensi penulisan kode, penyusunan struktur pengujian, dan penyusunan dokumentasi laporan; seluruh kode telah dipahami dan diuji oleh anggota kelompok.
