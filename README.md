# E-Ibadah

Aplikasi Flutter berdasarkan laporan projek *Ibadah Practical System*
(PSM1_CB23131), dalam Bahasa Melayu, sesuai untuk pelajar sekolah rendah.
Satu kod sumber, dua antara muka:

- **Web → Portal Admin** (untuk guru/ustazah): urus topik, kuiz,
  multimedia (video/animasi), audio (bacaan doa), **akaun pelajar**,
  kemajuan individu pelajar, dan pengumuman.
- **Mudah alih (Android/iOS) → Portal Pelajar**: lihat topik Wudhuk/Solat/
  Doa, tonton video, dengar bacaan, ambil kuiz, semak markah, dan berlatih
  dengan **dua ciri AI**.

Aplikasi ini disambungkan kepada pangkalan data **Supabase (PostgreSQL)**
sebenar - tiada data contoh (demo) digunakan. Semua kandungan (topik,
kuiz, multimedia, audio, pengumuman, akaun pelajar, kemajuan topik,
keputusan kuiz)
dibaca dan ditulis terus daripada pangkalan data.

## Pendaftaran akaun

- **Hanya admin boleh mendaftarkan akaun pelajar baharu**, melalui
  "Akaun Pelajar → Daftar Seorang" atau "Daftar Ramai-ramai / CSV" di
  Portal Admin.
- Admin juga boleh mendaftar ramai pelajar sekali gus atau import CSV.
  Lajur CSV: `full_name,username,password,class_name`; `class_name` pilihan.
  Padam fail CSV selepas import kerana ia mengandungi kata laluan awal.
- Tiada laluan pendaftaran awam untuk pelajar. Pelajar log masuk dengan
  nama pengguna & kata laluan yang diberikan oleh guru.

## Ciri AI

1. **Semakan Pergerakan Solat** (Computer Vision / Pose Estimation) -
   pelajar ambil gambar semasa buat pergerakan solat (berdiri, ruku',
   sujud), dan Google ML Kit Pose Detection (berjalan terus di dalam
   telefon, tiada kunci API diperlukan) menyemak postur secara heuristik
   mudah (contohnya sudut belakang semasa ruku').
2. **Semakan Bacaan Doa** (Speech-to-Text) - pelajar rakam bacaan
   mereka, rakaman dihantar ke OpenAI Whisper API untuk ditukar kepada
   teks, kemudian dibandingkan dengan teks bacaan sebenar (yang admin
   masukkan semasa memuat naik audio) untuk memberi skor & maklum balas.

   Ini memerlukan kunci API OpenAI - lihat langkah 3 di bawah.

   > **Nota keselamatan**: Untuk aplikasi pengeluaran, panggil OpenAI
   > melalui Supabase Edge Function supaya kunci API tidak terdedah di
   > dalam aplikasi mudah alih. Kod di sini memanggil OpenAI terus
   > daripada peranti untuk memudahkan demo/PSM.

   > **Nota teknikal**: Kod pengesanan postur (`pose_practice_screen.dart`)
   > ditulis mengikut corak biasa pakej `google_mlkit_pose_detection`,
   > tetapi belum dapat diuji dalam persekitaran yang menjana fail ini
   > (tiada Flutter SDK/kamera). Sila semak semula terhadap dokumentasi
   > pakej rasmi di pub.dev jika berlaku ralat kompilasi berkaitan nama
   > medan (`PoseLandmark`, dsb.) selepas `flutter pub get`.

## Langkah persediaan

### 1. Cipta projek Supabase

1. Daftar/log masuk di [supabase.com](https://supabase.com) dan cipta
   projek baharu.
2. Buka **SQL Editor**, salin kandungan `supabase_schema.sql` (disertakan
   dalam folder ini), dan jalankannya. Ini akan mencipta semua jadual,
   bucket Storage `multimedia` (MP4), polisi muat naik demo, dan satu
   akaun admin permulaan. Jika skema pernah dijalankan sebelum ini, jalankan
   semula skrip terkini supaya bucket Storage turut dicipta.
3. Buka **Project Settings → API**, salin **Project URL** dan **anon
   public key**.
   Aplikasi menggunakan log masuk tersendiri, bukan Supabase Auth; polisi
   Storage `anon` untuk muat naik/pembersihan sesuai untuk demo sahaja dan
   tidak selamat untuk pengeluaran.

### 2. Sambungkan aplikasi ke Supabase

Buka `lib/supabase_config.dart` dan gantikan:

```dart
static const String url = 'https://YOUR-PROJECT.supabase.co';
static const String anonKey = 'YOUR-SUPABASE-ANON-KEY';
```

dengan nilai sebenar daripada projek Supabase anda.

### 3. (Pilihan) Sediakan AI Semakan Bacaan

Buka `lib/ai_config.dart` dan gantikan:

```dart
static const String openAiApiKey = 'YOUR-OPENAI-API-KEY';
```

dengan kunci API OpenAI anda (dari platform.openai.com/api-keys). Tanpa
ini, ciri "Semakan Bacaan Doa" akan memaparkan mesej ralat, tetapi
seluruh aplikasi lain tetap berfungsi.

### 4. Jana platform & pasang pakej

Projek ini ditulis tanpa akses kepada Flutter SDK, jadi folder
`android/`, `ios/`, `web/` dsb. belum wujud. Janakannya (tidak akan
menyentuh `lib/` atau `pubspec.yaml`):

```bash
cd e_ibadah
flutter create .
flutter pub get
```

### 5. Kebenaran (Android/iOS)

Ciri AI memerlukan akses kamera & mikrofon. Selepas `flutter create .`,
tambah kebenaran berikut:

**Android** (`android/app/src/main/AndroidManifest.xml`, dalam tag
`<manifest>`):

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

**iOS** (`ios/Runner/Info.plist`):

```xml
<key>NSCameraUsageDescription</key>
<string>E-Ibadah memerlukan kamera untuk menyemak pergerakan solat.</string>
<key>NSMicrophoneUsageDescription</key>
<string>E-Ibadah memerlukan mikrofon untuk menyemak bacaan doa.</string>
```

### 6. Jalankan

```bash
# Portal Admin (web)
flutter run -d chrome

# Portal Pelajar (mudah alih, dengan emulator/peranti disambungkan)
flutter run
```

## Akaun admin permulaan

Skrip `supabase_schema.sql` mencipta satu akaun admin:

| Nama Pengguna | Kata Laluan |
|---------------|-------------|
| admin         | admin123    |

Tukar kata laluan ini (atau daftar admin lain terus di jadual
`app_users` dalam Supabase) selepas persediaan awal. Semua akaun pelajar
perlu didaftarkan oleh admin melalui aplikasi.

## Struktur projek

```
lib/
  main.dart                    # titik masuk, inisialisasi Supabase & providers
  app.dart                     # laluan ke Admin (web) atau Pelajar (mudah alih)
  supabase_config.dart         # URL & anon key Supabase
  ai_config.dart                # kunci API OpenAI Whisper
  theme.dart                   # warna/tema kongsi
  models/                      # AppUser, Topic, Quiz, Multimedia, Audio, Announcement
  services/
    auth_service.dart          # log masuk, daftar pelajar (admin sahaja), urus akaun
    data_service.dart          # CRUD topik/kuiz/multimedia/audio/pengumuman/keputusan
    speech_service.dart        # panggilan Whisper API + skor persamaan teks
  screens/
    admin/                     # papan pemuka, urus topik/kuiz/multimedia/audio/
                                # akaun pelajar (+ daftar pelajar)/pengumuman
    student/                   # utama, topik, kuiz, markah, dan hab AI
                                # (semakan pergerakan solat + semakan bacaan doa)
  widgets/
    app_card.dart               # kad UI kongsi
```

## Skema pangkalan data

Lihat `supabase_schema.sql` untuk struktur penuh jadual: `app_users`,
`topics`, `quizzes`, `quiz_questions`, `multimedia`, `audios`,
`announcements`, `quiz_results`, `topic_progress`. Jadual `topic_progress`
merekod kali terakhir pelajar membuka setiap bahan/topik. Soalan kuiz
menyimpan lokasi gambar soalan dan gambar pilihan jawapan dalam
`quiz_questions`; fail gambar diletakkan dalam bucket Storage `quiz-images`.
Jalankan semula skrip skema selepas mengemas kini aplikasi untuk
mencipta/mengemas kini jadual dan bucket.

## Nota tambahan / langkah seterusnya

- **Muat naik video**: di Portal Admin → Multimedia, pilih fail `.mp4`.
  Fail disimpan dalam bucket Supabase Storage `multimedia`; maklumat fail
  dan topik disimpan dalam jadual `multimedia`. Admin boleh pratonton fail
  melalui butang main pada kad multimedia.
- **Main balik video**: video MP4 yang dimuat naik dipaparkan dalam
  halaman topik pelajar. Pastikan bucket Storage `multimedia` public supaya
  pemain boleh membaca fail tersebut.
- **Gambar kuiz**: admin boleh melampirkan imej JPG, PNG atau WebP pada
  soalan dan setiap pilihan jawapan. Jalankan skrip `supabase_schema.sql`
  yang terkini supaya kolum dan bucket `quiz-images` tersedia.
- **Row Level Security (RLS)**: RLS dimatikan buat masa ini untuk
  memudahkan pembangunan. Aktifkan & tulis polisi yang sesuai sebelum
  pengeluaran sebenar.
