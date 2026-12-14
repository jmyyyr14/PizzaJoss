# PizzaJoss (`aplikasipa`)

Aplikasi mobile edukasi kewirausahaan berbasis **Flutter** untuk siswa SMP. Siswa belajar konsep dasar wirausaha melalui simulasi mengelola kedai pizza dan burger, kuis interaktif di tiap level, materi pelajaran per jenjang kelas, asisten tanya jawab wirausaha, serta papan peringkat kelas.

Aplikasi ini terhubung langsung dengan repositori backend dan dashboard guru:
- **Teacher Dashboard:** https://github.com/jmyyyr14/Teacher-dashboard

---

## Fitur Utama

1. **Beranda (`MainShell` & `MainMenu`)**
   - Pencarian level secara langsung, banner ajakan bermain, akses cepat ke Materi, Game, Chatbot, dan Peringkat, serta quotes motivasi harian.
2. **Game Simulasi & Kuis 3 Level (`UiLevel`, `GameLevelScreen`, `QuizPopup`)**
   - **Level 1 (Pemula):** 10 pelanggan, 2 topping per pesanan, durasi 120 detik.
   - **Level 2 (Menengah):** 12 pelanggan, 3 topping per pesanan, durasi 100 detik.
   - **Level 3 (Ahli):** 14 pelanggan, 4 topping per pesanan, durasi 85 detik.
   - Kuis kewirausahaan muncul otomatis setiap melayani 2 pelanggan dengan opsi jawaban teracak dan penjelasan singkat.
3. **Materi Belajar (`MateriBelajar`)**
   - Tab kategori **Kelas 7**, **Kelas 8**, dan **Kelas 9** yang terhubung ke API Teacher Dashboard.
4. **Papan Peringkat (`LeaderboardPage`)**
   - Podium 3 besar dan daftar peringkat lengkap per kelas (**7A** hingga **9D**).
5. **Tanya Wirausaha (`ChatbotScreen`)**
   - Asisten tanya jawab kewirausahaan dengan mode online (OpenRouter) maupun fallback offline otomatis jika kunci API tidak disetel.
6. **Pengaturan Terpadu (`PengaturanPage`)**
   - Ubah profil siswa, kontrol musik latar (`just_audio`) dan efek getar, toggle quotes harian, pengingat belajar harian pukul 19:00 WIB, Kebijakan Privasi, Syarat & Ketentuan, serta fitur hapus data lokal.

---

## Integrasi dengan Teacher Dashboard

Aplikasi ini berkomunikasi dengan backend **Teacher Dashboard** (`https://github.com/jmyyyr14/Teacher-dashboard`) menggunakan endpoint berikut (dikonfigurasi melalui `API_BASE_URL` pada `lib/core/config/app_config.dart`):

| Method | Endpoint | Kegunaan |
|---|---|---|
| `GET` | `/api/materi` | Mengambil daftar materi belajar (`id`, `judul`, `deskripsi`, `kelas`, `file_url`) |
| `GET` | `/api/leaderboard` | Mengambil data skor seluruh siswa untuk papan peringkat |
| `POST` | `/api/leaderboard` | Mengirim skor game, skor kuis, dan waktu pengerjaan per level siswa |

Contoh payload `POST /api/leaderboard` (hanya field level yang sedang dimainkan yang dikirim):

```json
{
  "nama_siswa": "Budi Santoso",
  "kelas": "7A",
  "tahun_ajaran": "2025/2026",
  "semester": "Ganjil",
  "skor_game_level1": 100,
  "skor_kuis_level1": 20,
  "waktu_pengerjaan_level1": 74
}
```

---

## Struktur Proyek

```text
aplikasipa/
├── lib/
│   ├── core/
│   │   ├── config/app_config.dart        # Konfigurasi API_BASE_URL & OPENROUTER_API_KEY
│   │   ├── theme/app_theme.dart          # Palet warna, tipografi, dan ThemeData
│   │   └── widgets/app_chrome.dart       # Komponen UI bersama & state views
│   ├── helpers/
│   │   └── level_progress.dart           # Penyimpanan progres level di SharedPreferences
│   ├── level/
│   │   ├── level_config.dart             # Konfigurasi parameter Level 1, 2, dan 3
│   │   ├── game_level_screen.dart        # Layar gameplay utama PizzaJoss
│   │   ├── level_1.dart ... level_3.dart # Wrapper rute per level
│   │   └── ui_level.dart                 # Halaman pilih level & dialog profil siswa
│   ├── logic/
│   │   ├── customer_manager.dart         # Pengelola antrean pelanggan aktif
│   │   └── spawn_manager.dart            # Generator pesanan & parser menu/topping
│   ├── models/
│   │   └── customer.dart                 # Model data pelanggan
│   ├── quiz/
│   │   ├── quiz_data.dart                # Bank soal kewirausahaan Level 1, 2, dan 3
│   │   └── quiz_popup.dart               # Dialog kuis interaktif
│   ├── screen/
│   │   ├── splash_screen.dart            # Layar pembuka aplikasi
│   │   ├── main_shell.dart               # Navigasi bawah 4 tab utama
│   │   ├── main_menu.dart                # Halaman Beranda
│   │   ├── materi_belajar.dart           # Halaman Materi Belajar
│   │   ├── leaderboard.dart              # Halaman Peringkat
│   │   ├── chatbot_screen.dart           # Halaman Tanya Wirausaha
│   │   ├── pengaturan_page.dart          # Halaman Pengaturan & Privasi
│   │   └── game_edukasi.dart             # Entry wrapper menuju UiLevel
│   ├── services/
│   │   ├── audio_service.dart            # Pengelola BGM & SFX berbasis just_audio
│   │   ├── leaderboard_service.dart      # Klien HTTP GET/POST papan peringkat
│   │   └── materi_service.dart           # Klien HTTP GET materi & validasi URL
│   └── main.dart                         # Entry point aplikasi
└── test/
    └── widget_test.dart                  # Unit test & widget smoke test
```

---

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK (`>=3.0.0`, diuji pada Flutter `3.44.9` / Dart `3.12.2`)
- Backend **Teacher Dashboard** sudah berjalan (`https://github.com/jmyyyr14/Teacher-dashboard`)

### Langkah Menjalankan

1. Masuk ke folder proyek dan unduh dependensi:
   ```bash
   cd aplikasipa
   flutter pub get
   ```

2. Jalankan aplikasi dengan mengarahkan `API_BASE_URL` ke server Teacher Dashboard Anda:
   ```bash
   flutter run --dart-define=API_BASE_URL=https://domain-teacher-dashboard-anda
   ```
   *(Opsional)* Jika ingin mengaktifkan AI chatbot online via OpenRouter, tambahkan:
   ```bash
   flutter run \
     --dart-define=API_BASE_URL=https://domain-teacher-dashboard-anda \
     --dart-define=OPENROUTER_API_KEY=isi_api_key_anda
   ```
   Jika `OPENROUTER_API_KEY` tidak diisi, fitur **Tanya Wirausaha** tetap berjalan menggunakan mode jawaban lokal (offline).

3. Jalankan analisis statis dan seluruh unit/widget test:
   ```bash
   flutter analyze
   flutter test
   ```

---

## Catatan Build Release

Sebelum memublikasikan aplikasi ke Play Store atau App Store:
- Ganti `applicationId` / `namespace` dari `com.example.aplikasipa` pada `android/app/build.gradle` dan `PRODUCT_BUNDLE_IDENTIFIER` pada `ios/Runner.xcodeproj/project.pbxproj`.
- Konfigurasikan release signing keystore pada `android/app/build.gradle` agar tidak menggunakan `signingConfigs.debug`.
- Pastikan `API_BASE_URL` menggunakan **HTTPS** agar diizinkan oleh Android 9+ dan iOS App Transport Security (ATS).
