# AGENTS.md — JQ' Tools

Panduan untuk AI coding agent (dan manusia) yang mengerjakan repo ini.
Baca seluruhnya sebelum mengubah kode. Langkah pengerjaan ada di `LANGKAH.md`.

---

## 1. Ringkasan proyek

- Nama tampilan: **JQ' Tools**. Package id: `jq_tools`. Org: `com.jq`.
- Aplikasi mobile **Flutter/Dart** berisi kumpulan tool. Tool pertama: **AI Remove Background**.
- Semua **gratis**, jalan **offline di perangkat (on-device)**. Tanpa server, tanpa API berbayar, tanpa iklan, tanpa tracking.
- Prioritas utama: **ringan dan tidak lag di HP lama**.
- Platform utama: Android (minSdk 23 / Android 6.0). iOS ditunda sampai diputuskan.

## 2. Aturan keras (jangan dilanggar)

1. Jangan pakai WebView atau library JavaScript (Lenis, GSAP, ScrollTrigger, Motion/Framer). Semua animasi harus native Flutter.
2. Jangan ada panggilan jaringan di fitur remove background. Semua proses lokal.
3. Jangan proses gambar di main isolate. Decode, inference, dan post-processing wajib di `Isolate`.
4. Jangan tambah dependency berbayar atau yang butuh API key.
5. Jangan pakai `BackdropFilter`/blur berlapis di dalam list yang bisa di-scroll.
6. Satu perubahan = satu tujuan jelas. Jangan refactor besar tanpa diminta.

## 3. Tech stack

| Kebutuhan | Pilihan |
|---|---|
| Framework | Flutter (stable terbaru), Dart |
| State management | `flutter_riverpod` |
| Routing | `go_router` |
| Animasi masuk / efek | `flutter_animate` |
| Scroll reveal & judul per kata | Custom (`ScrollController` + sliver), tanpa package |
| AI inference | `onnxruntime` (model ONNX). Alternatif: `tflite_flutter` |
| Model | U²-Net kecil (`u2netp`, ±5 MB, Apache 2.0). Cek lisensi sebelum ganti model |
| Pengolahan gambar | `image` (hanya untuk operasi di isolate), `dart:ui` untuk decode + downscale |
| Pilih / simpan / bagikan | `image_picker`, `gal`, `share_plus`, `path_provider` |
| Font | Bundel di `assets/fonts/` (jangan ambil dari jaringan) |

Tambahkan dependency dengan `flutter pub add <nama>` agar versi terbaru yang kompatibel terpilih.

## 4. Perintah

```bash
flutter pub get
dart format .
flutter analyze            # harus 0 warning
flutter test
flutter run --profile      # ukur performa di profile mode, bukan debug
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

## 5. Struktur folder

```
lib/
  main.dart
  app/                  # MaterialApp, router, provider root
  core/
    theme/              # design tokens + widget skeuomorphism
    motion/             # WordReveal, ScrollReveal, PressEffect
    utils/              # helper isolate, helper gambar
    services/           # simpan galeri, share, izin
    tools_registry.dart # daftar semua tool (lihat bagian 10)
  features/
    home/
    remove_bg/
      data/             # load model, inference (ONNX)
      domain/           # post-processing mask, entity
      presentation/     # screen, widget, provider
    <fitur_baru>/
assets/
  models/               # u2netp.onnx
  textures/             # tekstur skeuomorphism (webp)
  fonts/
test/
```

Aturan: file ≤ 300 baris, widget besar dipecah, logika bisnis tidak boleh di dalam widget.

## 6. Pipeline Remove Background

1. **Pick**: pilih gambar dari galeri/kamera.
2. **Decode + downscale** ke ukuran input model (U²-Net: 320×320) lewat `dart:ui` dengan `targetWidth/targetHeight`, agar hemat memori.
3. **Preprocess**: ubah ke float, normalisasi mean `[0.485, 0.456, 0.406]` dan std `[0.229, 0.224, 0.225]`, susun format NCHW.
4. **Inference** di isolate. Session model dibuat di dalam isolate dan dipakai ulang selama layar aktif.
5. **Postprocess mask** (supaya hasil sudah rapi dari AI):
   - normalisasi min–max output, lalu sigmoid/threshold lembut
   - upscale mask ke resolusi gambar asli (bilinear)
   - haluskan tepi: blur kecil 1–2 px pada alpha
   - kikis 1 px (erode) untuk menghilangkan halo warna latar
   - buang noda kecil yang terpisah dari objek utama
6. **Compose**: terapkan mask sebagai alpha ke gambar asli.
7. **Rapikan manual**: kuas Hapus/Pulihkan pada layer mask. Undo/redo menyimpan **daftar goresan**, bukan bitmap penuh.
8. **Ekspor**: PNG transparan, simpan ke galeri, share, opsi ganti latar.

## 7. Anggaran performa (target)

- Cold start < 2 detik di HP kelas low-end.
- Inference + postprocess < 5 detik untuk foto 12 MP.
- Memori puncak < ±250 MB. Jangan simpan banyak salinan bitmap resolusi penuh.
- Ukuran APK per-ABI < 30 MB.
- Scroll dan animasi target 60 fps; jika tidak tercapai, aktifkan **mode hemat** (lihat bagian 9).

## 8. Desain: skeuomorphism cerah

Token awal (boleh disesuaikan, tapi simpan di `core/theme/`):

| Token | Nilai awal |
|---|---|
| Latar | krem `#FFF4E0` |
| Primer | biru langit `#6EC6FF` |
| Aksen 1 | koral `#FF8A65` |
| Aksen 2 | mint `#7EE0B5` |
| Aksen 3 | kuning `#FFD54F` |
| Teks | `#2B2B3A` |

Aturan tampilan:
- Tombol/kartu terlihat timbul: gradasi tipis atas→bawah, border highlight tipis di atas, **maksimal 2 `BoxShadow`** (terang di kiri-atas, gelap di kanan-bawah).
- Tekstur pakai gambar pra-render (`assets/textures/*.webp`), bukan efek runtime.
- Buat widget reusable: `SkeuoCard`, `SkeuoButton`, `SkeuoToggle`, `SkeuoSlider`. Jangan menulis dekorasi ulang di tiap layar.
- Pastikan kontras teks cukup di atas warna cerah (minimal 4.5:1).

## 9. Animasi (padanan dari permintaan awal)

| Yang diminta | Implementasi di Flutter |
|---|---|
| Lenis (smooth scroll) | `BouncingScrollPhysics` / custom `ScrollPhysics`. Scroll mobile sudah inertial |
| Motion: animasi masuk | `flutter_animate` (`fadeIn`, `slideY`, `scale`, stagger lewat `interval`) |
| Motion: hover | `PressEffect`: skala 0.96 + kurangi shadow saat ditekan (mobile tidak punya hover) |
| GSAP + ScrollTrigger | `ScrollReveal`: progres 0–1 dihitung dari posisi widget terhadap viewport |
| Judul muncul per kata | `WordReveal`: tiap kata punya progres sendiri (opacity + geser Y) mengikuti scroll |

Aturan:
- Bungkus bagian yang sering berubah dengan `RepaintBoundary`.
- Hormati `MediaQuery.disableAnimations` (matikan animasi bila aktif).
- **Mode hemat**: bila FPS rendah atau perangkat lama, kurangi stagger, matikan efek sekunder, pakai shadow tunggal.

## 10. Menambah tool baru

1. Buat folder `lib/features/<nama_tool>/` dengan `data/`, `domain/`, `presentation/`.
2. Daftarkan di `lib/core/tools_registry.dart` (id, nama, ikon, route, deskripsi singkat).
3. Pakai widget dari `core/theme` dan `core/motion`; jangan buat gaya baru.
4. Jika butuh model AI baru, taruh di `assets/models/`, catat ukuran dan lisensinya di `docs/models.md`.
5. Tambahkan tes untuk logika di `domain/`.

## 11. Gaya kode

- `dart format` dan `flutter analyze` harus bersih.
- Gunakan `const` sebisa mungkin. Hindari `setState` untuk state yang dipakai lintas widget; pakai Riverpod.
- Nama file `snake_case`, kelas `PascalCase`.
- Komentar menjelaskan **kenapa**, bukan **apa**.
- Error ditangani dengan pesan ramah di UI (bukan crash): gambar rusak, memori kurang, izin ditolak.

## 12. Pengujian

- Unit test: fungsi post-processing mask (erode, blur, hapus noda), registry tool.
- Widget test: `WordReveal` (opacity naik seiring scroll), `PressEffect`.
- Manual: jalankan di HP lama atau emulator dengan RAM kecil dalam `--profile`; cek jank di DevTools.

## 13. Definition of done (per fitur)

- [ ] Jalan offline
- [ ] `flutter analyze` 0 warning, tes lulus
- [ ] Tidak ada kerja berat di main isolate
- [ ] Teruji di perangkat/emulator low-end tanpa jank berarti
- [ ] Mengikuti design system dan aturan animasi
- [ ] Penjelasan singkat ditambahkan ke `LANGKAH.md` atau `docs/`

## 14. Cara agent melapor

Setelah menyelesaikan satu langkah:
1. Jelaskan apa yang dibuat dan **kenapa** (3–5 kalimat, bahasa Indonesia sederhana).
2. Sebut file yang berubah.
3. Jalankan `flutter analyze` dan laporkan hasilnya.
4. Berhenti dan tunggu konfirmasi sebelum lanjut ke langkah berikutnya.
