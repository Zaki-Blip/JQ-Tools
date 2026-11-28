# JQ' Tools

**JQ' Tools** adalah aplikasi mobile Flutter berisi kumpulan alat gambar yang
berjalan **100% offline di perangkat**. Tanpa server, tanpa API key, tanpa iklan,
tanpa tracking, dan tanpa izin INTERNET.

Tool pertama: **AI Remove Background** — menghapus latar foto memakai model
U²-Net (`u2netp.onnx`) lewat ONNX Runtime, seluruhnya di HP.

---

## Fitur AI Remove Background

- **On-device & privat.** Foto tidak pernah diunggah ke mana pun.
- **Model ringan.** `u2netp.onnx` ±4,36 MB (4.574.861 byte), lisensi Apache 2.0.
- **Rapi otomatis.** Mask AI dinormalisasi, diperbesar bilinear, dierosi 1 px,
  diblur 1 px, dan noda kecil dibuang.
- **Kuas manual.** Hapus/Pulihkan, ukuran kuas, undo/redo. Riwayat disimpan
  sebagai daftar goresan (bukan bitmap) agar hemat memori.
- **Sebelum/sesudah.** Slider pembanding di atas latar kotak-kotak netral.
- **Latar pas foto.** Merah, biru, putih, abu, hitam, mint, atau PNG transparan.
- **Simpan & bagikan.** Simpan ke galeri (`gal`) atau bagikan (`share_plus`).
- **Error yang terlihat.** Jika gagal, layar menampilkan tahap yang gagal,
  pesan ramah, tombol **Coba lagi**, dan **Salin detail error**.
- **Layar Diagnostik.** Memeriksa model, ONNX Runtime, sesi, inferensi dummy,
  post-processing, dan info perangkat.

Semua proses berat (decode, inference, olah piksel) berjalan di isolate.
Batas waktu proses 60 detik agar tidak menggantung.

---

## Desain

Gaya minimal, flat, dan tenang:

- Satu warna aksen, sisanya netral. Tanpa gradasi, glow, bayangan tebal, atau
  tekstur.
- Border 1 px, radius 12, jarak kelipatan 8, teks rata kiri, font sistem.
- **Terang:** latar `#FAFAFA`, permukaan `#FFFFFF`, teks `#111827`, aksen
  `#2563EB`, border `#E5E7EB`.
- **Gelap:** latar `#0F1115`, permukaan `#181B20`, teks `#E8EAED`, aksen
  `#6EA8FE`, border `#2A2F36`.
- Animasi hanya `WordReveal` (judul, cepat dan subtil) dan `PressEffect`
  (tekanan tombol ringan). Keduanya menghormati `MediaQuery.disableAnimations`.

Pilihan tema: **Ikuti Sistem** (default), **Terang**, **Gelap**. Disimpan di
`shared_preferences` dan diterapkan lewat `ThemeMode`.

---

## Unduh & pasang di Android

APK rilis dibuat per arsitektur. Repositori ini **tidak menyediakan link unduhan
otomatis** — ganti penanda di bawah dengan URL rilis milikmu.

| File APK | Arsitektur | Ukuran | Kapan dipakai |
|---|---|---|---|
| `app-arm64-v8a-release.apk` | ARM 64-bit | ±35 MB | **Disarankan** untuk hampir semua HP Android modern (2017 ke atas). |
| `app-armeabi-v7a-release.apk` | ARM 32-bit | ±28 MB | HP lama yang masih 32-bit. |
| ~~`app-x86_64-release.apk`~~ | x86_64 | — | **Tidak didukung.** Paket `onnxruntime` 1.4.1 tidak membawa `libonnxruntime.so` untuk x86_64, jadi fitur AI selalu gagal di APK ini. Emulator x86_64 tidak bisa dipakai untuk menguji AI. |

Minimum: **Android 7.0 (API 24)**.

> Catatan: Flutter 3.35 menetapkan minimum API 24. Menulis `minSdk = 23` akan
> otomatis ditulis ulang menjadi 24 oleh `flutter build`, jadi proyek ini
> memakai 24 secara eksplisit.

Langkah pemasangan:

1. Unduh APK sesuai arsitektur HP (lihat informasi perangkat di HP, atau cek
   `adb shell getprop ro.product.cpu.abi`).
2. Buka file APK, pilih **Install**.
3. Jika diminta, aktifkan **Izinkan instalasi dari sumber ini**.
4. Jika muncul "Aplikasi tidak terpasang", pastikan APK sesuai ABI dan versi
   Android memenuhi minSdk 24.

Halaman rilis: `https://github.com/USERNAME/REPO/releases` — **isi `USERNAME`
dan `REPO` secara manual**.

---

## Pengembangan

### Prasyarat

Diverifikasi pada mesin pengembangan ini:

| Kebutuhan | Versi |
|---|---|
| Flutter | **3.35.4** (stable, Dart **3.9.2**) |
| JDK | **17 atau lebih baru** (dipakai: JDK 21 dari Android Studio) |
| Android SDK | compileSdk 36, minSdk **24**, targetSdk 36 |
| NDK | mengikuti `flutter.ndkVersion` |

Flutter 3.35.4 wajib karena `pubspec.yaml` memakai `sdk: ^3.9.2`.

### Menjalankan

```bash
flutter pub get
flutter run --profile        # ukur performa; debug jauh lebih lambat
```

### Pemeriksaan wajib

```bash
dart format .
flutter analyze              # harus 0 masalah
flutter test                 # harus lulus
```

> Catatan Windows: jika path proyek mengandung apostrof (mis. `JQ'Tools`),
> `flutter test` bisa gagal karena Flutter menulis path itu ke file Dart
> sementara tanpa escape. Jalankan tes lewat junction tanpa apostrof:
>
> ```powershell
> New-Item -ItemType Junction -Path C:\laragon\www\jq_tools_test -Target "C:\laragon\www\JQ'Tools"
> cd C:\laragon\www\jq_tools_test
> flutter test
> ```

### Membangun APK rilis

```bash
# APK per ABI (hanya ARM, sesuai library ONNX yang tersedia)
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64

# Satu APK universal berisi arm64-v8a + armeabi-v7a
flutter build apk --release --target-platform android-arm64
```

Hasil ada di `build/app/outputs/flutter-apk/`.

Jangan menambahkan `--obfuscate` sebelum build tanpa obfuscate terbukti jalan.
Jika tetap ingin, simpan simbolnya:

```bash
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 \
  --obfuscate --split-debug-info=build/symbols
```

Catatan build:

- `abiFilters` di `android/app/build.gradle.kts` dibatasi ke `arm64-v8a` dan
  `armeabi-v7a` untuk APK universal. Saat `--split-per-abi`, filter itu
  dimatikan otomatis karena AGP menolak keduanya aktif bersamaan.
- R8/minify dimatikan. `android/app/proguard-rules.pro` berisi aturan keep
  untuk ONNX Runtime dan plugin bila nanti minify diaktifkan.
- Tidak ada izin INTERNET di manifest rilis.
- Build ini masih memakai debug signing key. Ganti dengan keystore rilis
  sebelum publikasi.

---

## Mengganti logo aplikasi

1. Ganti ketiga file di `assets/icon/` (ukuran 1024×1024):
   - `icon.png` — ikon legacy, latar penuh.
   - `icon_foreground.png` — transparan, logo di tengah ±60% kanvas.
   - `icon_monochrome.png` — siluet putih transparan untuk Android 13+.
2. Jalankan:

   ```bash
   dart run flutter_launcher_icons
   ```

3. Verifikasi `android/app/src/main/res/mipmap-*/ic_launcher.png` dan
   `mipmap-anydpi-v26/ic_launcher.xml` terbentuk, lalu build ulang APK.

Placeholder saat ini dibuat oleh `tool/generate_icons.py`: huruf **JQ'** putih
tebal di atas biru `#2563EB`. Jalankan ulang skrip itu jika ingin membuat
placeholder lagi:

```bash
python tool/generate_icons.py
```

Warna splash (`#2563EB`) disamakan dengan latar ikon di
`android/app/src/main/res/values/colors.xml`.

---

## Pemecahan masalah

### 1. Fitur Remove Background gagal

Mulai versi ini, kegagalan selalu ditampilkan di layar:

- **Tahap:** Pilih gambar / Baca gambar / Muat model AI / Siapkan mesin AI /
  Siapkan input AI / Proses AI / Baca hasil AI / Rapikan hasil / Gabungkan
  gambar / Simpan-bagikan.
- **Pesan ramah** dalam bahasa Indonesia.
- Tombol **Coba lagi**, **Pilih foto lain**, dan **Salin detail error**
  (menyalin error asli + stack trace ke clipboard).

Kirimkan hasil salinan itu saat melapor.

### 2. Layar Diagnostik

Buka **Pengaturan → Diagnostik** (atau langsung `/settings/diagnostics`).
Layar ini menjalankan enam pemeriksaan:

1. File model ada dan ukurannya wajar.
2. Byte model bisa dimuat.
3. Library native ONNX tersedia untuk ABI perangkat.
4. Sesi model bisa dibuat di isolate.
5. Inferensi dummy 320×320 berhasil dan output terbaca.
6. Post-processing mask berhasil.

Plus info perangkat: ABI, versi Android, dan versi aplikasi. Tombol
**Salin hasil diagnostik** menyalin semuanya sebagai teks.

### 3. Membaca log

```bash
# Linux / macOS / Git Bash
adb logcat | grep -iE "flutter|onnx|JQ"

# Windows PowerShell
adb logcat | Select-String -Pattern "flutter|onnx|JQ"
```

Semua log JQ' Tools memakai tag `JQ`.

### 4. Gejala umum

| Gejala | Kemungkinan penyebab | Tindakan |
|---|---|---|
| Gagal di "Siapkan mesin AI" | `libonnxruntime.so` tidak ada untuk ABI | Pakai APK arm64-v8a/armeabi-v7a, bukan x86_64 |
| Gagal di "Muat model AI" | APK tidak memuat aset model | Build ulang; cek `assets/models/u2netp.onnx` ada dan >1 MB |
| Timeout 60 detik | HP lambat / memori penuh | Tutup aplikasi lain; coba foto lebih kecil |
| "Format HEIC/HEIF belum didukung" | Format foto belum didukung | Ubah ke JPG/PNG lalu pilih lagi |
| Simpan gagal | Izin galeri ditolak | Pengaturan Android → Aplikasi → JQ' Tools → Izin |

---

## Struktur proyek

```
lib/
  main.dart                 # bootstrap, error handler, tema
  app/router.dart           # go_router
  core/
    logging/                # logger tag "JQ"
    motion/                 # WordReveal, ScrollReveal, PressEffect
    services/               # simpan galeri & share
    theme/                  # token warna, ThemeData, komponen reusable
    tools_registry.dart
  features/
    home/
    remove_bg/
      data/                 # engine ONNX + diagnostik
      domain/               # mask, goresan kuas, exception
      presentation/          # layar, provider, widget
    settings/               # Pengaturan + Diagnostik
assets/
  icon/                     # sumber ikon launcher
  models/                   # u2netp.onnx
test/                       # unit + widget test
tool/generate_icons.py      # pembuat ikon placeholder
docs/models.md              # atribusi & detail model
```

---

## Menambah tool baru

1. Buat `lib/features/<nama_tool>/{data,domain,presentation}`.
2. Daftarkan di `lib/core/tools_registry.dart` (id, nama, deskripsi, ikon,
   route, badge, `isAvailable`).
3. Tambahkan route di `lib/app/router.dart`.
4. Pakai komponen dari `lib/core/theme` dan `lib/core/motion`; jangan membuat
   gaya baru.
5. Model baru: taruh di `assets/models/`, catat ukuran + lisensi di
   `docs/models.md`.
6. Tulis tes untuk logika di `domain/`.

---

## Lisensi & atribusi

### Kode aplikasi

**TODO — pilih dan tulis lisensi yang jelas sebelum publikasi.** Repositori ini
belum menetapkan lisensi kode. Ganti paragraf ini dengan salah satu, misalnya:

- `MIT License` beserta file `LICENSE`, atau
- `Apache License 2.0` beserta file `LICENSE`, atau
- `Hak cipta © <TAHUN> <NAMA>. Semua hak dilindungi.`

Tanpa pernyataan lisensi yang eksplisit, kode tidak otomatis boleh dipakai
ulang oleh orang lain.

### Model AI

- **U²-Net / U²-Net Small (`u2netp`)** — Apache License 2.0, Xuebin Qin et al.
- File: `assets/models/u2netp.onnx` (4.574.861 byte,
  SHA-256 `309C8469258DDA742793DCE0EBEA8E6DD393174F89934733ECC8B14C76F4DDD8`).
- Detail lengkap, atribusi, dan cara mengutip: [docs/models.md](docs/models.md).
- Jika mengganti model, periksa lisensinya dan perbarui `docs/models.md`.
- Atribusi Apache 2.0 wajib tetap disertakan saat aplikasi didistribusikan.

### Dependency pihak ketiga

Lihat `pubspec.yaml` / `pubspec.lock`. Semua dependency yang dipakai gratis dan
tidak memerlukan API key.
