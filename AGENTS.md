# AGENTS.md — JQ' Tools

Panduan untuk AI coding agent (dan manusia) yang mengerjakan repo ini.
Baca seluruhnya sebelum mengubah kode. Langkah pengerjaan ada di `LANGKAH.md`.

---

## 1. Ringkasan proyek

- Nama tampilan: **JQ' Tools**. Package id: `jq_tools`. Org: `com.jq`.
- Aplikasi mobile **Flutter/Dart** berisi kumpulan tool. Tool pertama:
  **AI Remove Background**.
- Semua **gratis**, jalan **offline di perangkat**. Tanpa server, tanpa API
  berbayar, tanpa iklan, tanpa tracking, dan tanpa izin INTERNET.
- Prioritas: **ringan, tidak lag di HP lama, dan kesalahan selalu terlihat**.
- Platform utama: Android (minSdk 24 / Android 7.0). iOS ditunda.
  Catatan: Flutter 3.35 memaksa minimum 24, menulis `minSdk = 23` akan
  ditulis ulang otomatis oleh `flutter build`.

## 2. Aturan keras (jangan dilanggar)

1. Jangan pakai WebView atau library JavaScript. Semua animasi native Flutter.
2. Jangan ada panggilan jaringan. Tidak ada izin INTERNET di manifest rilis.
3. Jangan proses gambar di main isolate. Decode, inference, dan post-processing
   wajib di `Isolate`.
4. Jangan tambah dependency berbayar atau yang butuh API key.
5. Jangan pakai `BackdropFilter`/blur berlapis di dalam list yang bisa di-scroll.
6. Satu perubahan = satu tujuan jelas. Jangan refactor besar tanpa diminta.
7. **Jangan telan error.** Setiap kegagalan pipeline harus menjadi
   `RemoveBgException` dengan `stage`, pesan ramah, dan detail teknis.
8. Jangan hardcode nama input/output model ONNX. Ambil dari `OrtSession`.
9. Jangan memakai `rootBundle` di background isolate. Muat model di main
   isolate, kirim byte-nya ke isolate pekerja.

## 3. Tech stack

| Kebutuhan | Pilihan |
|---|---|
| Framework | Flutter **3.35.4** stable / Dart **3.9.2** |
| State management | `flutter_riverpod` 3.x |
| Routing | `go_router` |
| AI inference | `onnxruntime` 1.4.1 (dart:ffi + JNI) |
| Model | U²-Net kecil (`u2netp`, 4,36 MB, Apache 2.0) |
| Pengolahan gambar | `image` (hanya di isolate), `dart:ui` untuk decode + downscale |
| Pilih / simpan / bagikan | `image_picker`, `gal`, `share_plus`, `path_provider` |
| Preferensi & info | `shared_preferences`, `package_info_plus`, `device_info_plus` |
| Ikon launcher | `flutter_launcher_icons` (dev) |

Tambahkan dependency dengan `flutter pub add <nama>` agar versi kompatibel.

## 4. Perintah

```bash
flutter pub get
dart format .
flutter analyze                    # harus 0 masalah
flutter test                       # harus lulus
flutter run --profile              # ukur performa di profile mode
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
dart run flutter_launcher_icons    # setelah mengganti assets/icon/*
```

Catatan ABI: `ndk.abiFilters` hanya dipakai untuk APK universal, karena AGP
menolak `abiFilters` dan `splits.abi` aktif bersamaan. Saat `--split-per-abi`,
target platform sudah membatasi APK ke ARM.

Catatan Windows: path yang mengandung apostrof (mis. `JQ'Tools`) membuat
`flutter test` gagal karena file listener Flutter tidak meng-escape path. Jalankan
tes lewat junction tanpa apostrof (lihat `README.md`).

## 5. Struktur folder

```
lib/
  main.dart              # bootstrap, error handler, provider SharedPreferences
  app/router.dart        # rute go_router (/ , /remove-bg, /settings, /settings/diagnostics)
  core/
    logging/             # AppLogger, tag "JQ"
    motion/              # WordReveal, ScrollReveal, PressEffect
    services/            # GalleryService (gal + share_plus)
    theme/               # token warna, ThemeData, AppButton/AppCard/AppChip/AppSlider,
                         # theme_mode_provider
    tools_registry.dart
  features/
    home/
    remove_bg/
      data/              # remove_bg_engine.dart, remove_bg_diagnostics.dart
      domain/            # mask_processor, brush_stroke, remove_bg_exception, result
      presentation/      # screen, provider, widgets
    settings/            # settings_screen, diagnostics_screen
assets/
  icon/                  # icon.png, icon_foreground.png, icon_monochrome.png
  models/                # u2netp.onnx
test/                    # unit + widget test
tool/generate_icons.py   # pembuat ikon placeholder
docs/models.md           # atribusi & detail model
```

Aturan: usahakan file ≤ 300 baris. File pipeline inti (engine ONNX,
mask processor) boleh lebih besar asalkan tiap fungsi punya satu tanggung jawab
dan dikelompokkan dengan jelas. Widget besar dipecah, logika bisnis tidak boleh
di dalam widget.

## 6. Pipeline Remove Background

1. **Pick**: `image_picker` (`maxWidth/maxHeight` 2400). Validasi byte:
   tolak file kosong, >60 MB, dan format HEIC/HEIF/AVIF dengan pesan jelas.
   `null` (pengguna membatalkan) bukan error.
2. **Load model**: `rootBundle.load` di main isolate, validasi ukuran >1 MB dan
   bukan HTML/LFS, cache byte di `RemoveBgEngine._cachedModelBytes`.
3. **Decode + downscale**: `dart:ui` `ImageDescriptor` + `instantiateCodec`.
   Sisi terpanjang dibatasi `defaultMaxDimension` (2048 px); input model
   320×320 dibuat dari descriptor yang sama.
4. **Preprocess**: float32 NCHW `[1,3,320,320]`, normalisasi mean
   `[0.485,0.456,0.406]`, std `[0.229,0.224,0.225]`, urutan RGB.
5. **Inference** di isolate: `OrtEnv.instance.init()` per isolate, thread
   intra-op 2 / inter-op 1, nama input/output dari session, output pertama
   (hasil fusi U²-Net), semua objek native di-release di `finally`.
6. **Postprocess mask**:
   - normalisasi min–max (aman NaN/inf/max==min), sigmoid lembut
   - upscale bilinear ke resolusi gambar (≤2048)
   - erode 1 px, lalu box blur 1 px
   - buang noda kecil dengan BFS iteratif (`Int32List`), **bukan rekursi**
7. **Compose**: mask sebagai alpha pada RGBA asli → PNG.
8. **Rapikan manual**: kuas Hapus/Pulihkan, undo/redo menyimpan daftar
   goresan. Radius kuas disimpan sebagai fraksi lebar gambar agar tetap pas di
   layar dan saat ekspor.
9. **Ekspor**: PNG transparan atau warna latar solid; simpan ke galeri / share.

Semua kegagalan dibungkus `RemoveBgException` dengan salah satu stage:
`pick, decode, loadModel, createSession, preprocess, inference, parseOutput,
postprocess, compose, export`.

## 7. Anggaran performa (target)

- Cold start < 2 detik di HP kelas low-end.
- Inference + postprocess < 5 detik untuk foto 12 MP (setelah downscale).
- Memori puncak < ±250 MB. Jangan simpan banyak salinan bitmap resolusi penuh.
- Ukuran APK per-ABI < 40 MB (aktual ±35 MB arm64, ±28 MB armv7; libonnxruntime
  sendiri ±13,5 MB di arm64).
- Scroll dan animasi target 60 fps.
- Proses AI dibatalkan otomatis setelah 60 detik dan saat layar ditutup.

## 8. Desain: simple / flat

Token ada di `core/theme/app_colors.dart` (`AppPalette` + `AppColors`).

| Token | Terang | Gelap |
|---|---|---|
| Latar | `#FAFAFA` | `#0F1115` |
| Permukaan | `#FFFFFF` | `#181B20` |
| Teks | `#111827` | `#E8EAED` |
| Teks redup | `#6B7280` | `#9AA0A6` |
| Aksen | `#2563EB` | `#6EA8FE` |
| Border | `#E5E7EB` | `#2A2F36` |

Aturan tampilan:

- Satu warna aksen. Sisanya netral.
- Flat: tanpa gradasi, glow, bayangan tebal, tekstur, atau dekorasi.
- Border 1 px atau elevasi sangat halus. Radius 12. Jarak kelipatan 8.
- Teks rata kiri. Font sistem (jangan bundel banyak font).
- Ikon polos tanpa lingkaran berwarna. Jangan pakai emoji di UI.
- Komponen reusable: `AppButton`, `AppCard`, `AppChip`, `AppSlider` di
  `core/theme`. Jangan menulis dekorasi ulang di tiap layar.
- Kontras teks minimal 4.5:1 di kedua mode (diuji di `test/theme_test.dart`).
- Jangan hidupkan kembali skeuomorphism, gradasi, atau "mode hemat".

## 9. Animasi

| Kebutuhan | Implementasi |
|---|---|
| Judul muncul per kata | `WordReveal` (cepat, 25% tinggi layar) |
| Umpan balik tekan | `PressEffect` (skala 0.98) |
| Scroll reveal | `ScrollReveal` (dipakai hemat) |

Aturan:

- Hanya animasi halus/subtil. Tidak ada stagger berlebihan.
- Hormati `MediaQuery.disableAnimations` (matikan transform/animasi).
- Bungkus bagian yang sering berubah dengan `RepaintBoundary`.

## 10. Menambah tool baru

1. Buat `lib/features/<nama_tool>/` dengan `data/`, `domain/`,
   `presentation/`.
2. Daftarkan di `lib/core/tools_registry.dart` (id, nama, deskripsi, ikon,
   route, badge, `isAvailable`).
3. Tambahkan route di `lib/app/router.dart`.
4. Pakai widget dari `core/theme` dan `core/motion`; jangan buat gaya baru.
5. Model AI baru: taruh di `assets/models/`, catat ukuran dan lisensinya di
   `docs/models.md`.
6. Tambahkan tes untuk logika di `domain/`.

## 11. Gaya kode

- `dart format` dan `flutter analyze` harus bersih (0 masalah).
- Gunakan `const` sebisa mungkin. Hindari `setState` untuk state lintas widget;
  pakai Riverpod.
- Nama file `snake_case`, kelas `PascalCase`.
- Komentar menjelaskan **kenapa**, bukan **apa**.
- Error ditangani dengan pesan ramah + detail teknis, bukan crash dan bukan
  `catch` kosong.

## 12. Pengujian

- Unit test: `MaskProcessor` (termasuk mask 3000×3000), `BrushStroke`,
  `RemoveBgException`, registry tool, logika tema.
- Aset: `test/model_asset_test.dart` memastikan model ada dan >1 MB.
- Widget test: `WordReveal`, `PressEffect`, `AppColors.of`.
- Manual: jalankan di HP ARM (bukan emulator x86_64) dalam `--profile`, lalu
  buka **Pengaturan → Diagnostik**.

## 13. Definition of done (per fitur)

- [ ] Jalan offline
- [ ] `flutter analyze` 0 masalah, `flutter test` lulus
- [ ] Tidak ada kerja berat di main isolate
- [ ] Kegagalan menampilkan tahap + pesan + detail yang bisa disalin
- [ ] Mengikuti design system simple dan aturan animasi
- [ ] Penjelasan singkat ditambahkan ke `LANGKAH.md` atau `docs/`

## 14. Cara agent melapor

Setelah menyelesaikan satu langkah:

1. Jelaskan apa yang dibuat dan **kenapa** (3–5 kalimat, bahasa Indonesia).
2. Sebut file yang berubah.
3. Jalankan `flutter analyze` dan `flutter test`, laporkan hasil apa adanya.
4. Jangan menyatakan "sudah beres" tanpa bukti. Sebutkan bagian yang belum
   teruji jika tidak ada perangkat.
