# LANGKAH.md — Panduan membangun JQ' Tools

Tiap langkah berisi **apa yang dikerjakan**, **kenapa**, dan **hasil akhirnya**.
Kerjakan berurutan. Aturan lengkap ada di `AGENTS.md`.

Versi acuan: Flutter **3.35.4** / Dart **3.9.2**, minSdk **24**.

> Flutter 3.35 menetapkan minimum API 24. Menulis `minSdk = 23` akan otomatis
> ditulis ulang menjadi 24 oleh `flutter build`, jadi proyek ini memakai 24.

---

## Langkah 1 — Siapkan Flutter dan proyek

```bash
flutter doctor
flutter create --org com.jq --project-name jq_tools --platforms android .
```

Di `android/app/build.gradle.kts` atur:

```kotlin
compileOptions {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
defaultConfig {
    minSdk = 24
    if (!project.hasProperty("split-per-abi")) {
        ndk { abiFilters += listOf("arm64-v8a", "armeabi-v7a") }
    }
}
```

Ubah nama tampilan di `AndroidManifest.xml` menjadi `JQ' Tools`.

**Kenapa:** Flutter 3.35 memaksa minimum API 24. Filter ABI penting karena paket
`onnxruntime` 1.4.1 hanya membawa `libonnxruntime.so` untuk ARM; tanpa filter,
APK x86_64 akan dibuat tetapi fitur AI selalu gagal. Filter hanya dipakai untuk
APK universal karena AGP menolak `abiFilters` dan `splits.abi` bersamaan.

**Hasil:** proyek kosong yang bisa dijalankan dengan `flutter run`.

---

## Langkah 2 — Pasang dependency

```bash
flutter pub add flutter_riverpod go_router
flutter pub add image_picker gal share_plus path_provider
flutter pub add onnxruntime image shared_preferences package_info_plus device_info_plus
flutter pub add --dev flutter_launcher_icons
```

**Kenapa:**
- `flutter_riverpod`: state management ringan dan mudah dites.
- `go_router`: navigasi antar tool.
- `onnxruntime`: menjalankan model AI di HP tanpa internet.
- `image`: encode PNG (dan operasi piksel) di isolate.
- `shared_preferences`: menyimpan pilihan tema.

**Hasil:** `pubspec.yaml` terisi dan `flutter pub get` sukses.

---

## Langkah 3 — Struktur folder dan aset

Buat folder sesuai bagian 5 di `AGENTS.md`. Daftarkan aset:

```yaml
flutter:
  assets:
    - assets/models/
    - assets/icon/
```

Salin model ke `assets/models/u2netp.onnx` (harus ada, >1 MB, bukan file teks
atau pointer Git LFS). Cek dengan:

```bash
ls -l assets/models/u2netp.onnx
```

**Kenapa:** aset yang tidak terdaftar tidak ikut ke APK, dan itu penyebab paling
umum "model tidak ditemukan" di perangkat.

**Hasil:** `assets/models/u2netp.onnx` dan `assets/icon/*` siap dipakai.

---

## Langkah 4 — Design system simple (flat)

Buat di `core/theme/`:

1. `app_colors.dart`: `AppPalette` (ThemeExtension) + `AppColors.light/dark`.
2. `app_theme.dart`: `ThemeData` terang dan gelap.
3. Komponen reusable: `AppButton`, `AppCard`, `AppChip`, `AppSlider`.

Token:

| Token | Terang | Gelap |
|---|---|---|
| Latar | `#FAFAFA` | `#0F1115` |
| Permukaan | `#FFFFFF` | `#181B20` |
| Teks | `#111827` | `#E8EAED` |
| Aksen | `#2563EB` | `#6EA8FE` |
| Border | `#E5E7EB` | `#2A2F36` |

Aturan: border 1 px, radius 12, jarak kelipatan 8, tanpa gradasi/bayangan tebal,
satu warna aksen, teks rata kiri, font sistem.

**Kenapa:** gaya flat lebih tenang, konsisten, dan murah dirender di HP lama.
Dengan token + widget reusable, perubahan cukup di satu tempat.

**Hasil:** semua layar memakai komponen yang sama di kedua mode.

---

## Langkah 5 — Animasi ringan

- `PressEffect`: skala 0.98 saat ditekan, durasi 80 ms.
- `WordReveal`: judul muncul per kata, selesai dalam 25% tinggi layar.
- `ScrollReveal`: hanya dipakai bila perlu.

Semua memeriksa `MediaQuery.disableAnimationsOf(context)` dan langsung
menampilkan versi statis bila animasi sistem dimatikan.

**Kenapa:** layar sentuh tidak punya hover, jadi umpan balik tekan diberikan
saat ditekan. Animasi dibuat cepat dan subtil agar tidak mengganggu.

**Hasil:** Home dengan judul per kata dan tombol yang responsif.

---

## Langkah 6 — Home dan registry tool

Buat `core/tools_registry.dart` berisi daftar tool (id, nama, deskripsi, ikon,
route, badge, `isAvailable`). Home menampilkannya dalam `CustomScrollView` dan
`AppCard`.

**Kenapa:** menambah tool baru cukup mendaftar satu entri.

**Hasil:** Home otomatis menampilkan semua tool.

---

## Langkah 7 — Pilih gambar dan validasi input

1. Ambil gambar dengan `image_picker` (`maxWidth/maxHeight` 2400).
2. Jika `null`, berarti pengguna membatalkan — bukan error.
3. Baca byte, lalu validasi:
   - kosong → pesan "File foto kosong".
   - >60 MB → pesan "Foto terlalu besar".
   - HEIC/HEIF/AVIF → pesan "Ubah ke JPG atau PNG".
4. Bungkus semua kegagalan sebagai `RemoveBgException(stage: pick/decode)`.

**Kenapa:** `image_picker` bisa mengembalikan file yang tidak bisa dibaca.
Tanpa validasi, kegagalan muncul sebagai spinner tanpa penjelasan.

**Hasil:** gambar valid siap diproses, error selalu punya pesan.

---

## Langkah 8 — Decode dan preprocess di isolate

Muat model **di main isolate**:

```dart
final data = await rootBundle.load('assets/models/u2netp.onnx');
final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
```

Lalu kirim byte ke isolate. Di dalam isolate, decode dengan `dart:ui`:

```dart
final buffer = await ui.ImmutableBuffer.fromUint8List(imageBytes);
final descriptor = await ui.ImageDescriptor.encoded(buffer);
final codec = await descriptor.instantiateCodec(targetWidth: 320, targetHeight: 320);
```

Gunakan descriptor yang sama untuk gambar asli (sisi terpanjang maksimal 2048)
dan untuk input model 320×320.

Preprocess: float32 NCHW `[1,3,320,320]`, normalisasi mean
`[0.485,0.456,0.406]`, std `[0.229,0.224,0.225]`, urutan RGB.

**Kenapa:** `rootBundle` tidak tersedia di background isolate. Decode dengan
`targetWidth/targetHeight` menghindari memuat foto 12 MP penuh ke memori.

**Hasil:** tensor input siap dan gambar asli sudah diperkecil.

---

## Langkah 9 — Inference ONNX di isolate

```dart
final env = OrtEnv.instance;
OrtSessionOptions? options;
OrtSession? session;
OrtValueTensor? input;
OrtRunOptions? runOptions;
List<OrtValue?>? outputs;
try {
  env.init();
  options = OrtSessionOptions()
    ..setIntraOpNumThreads(2)
    ..setInterOpNumThreads(1)
    ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);
  session = OrtSession.fromBuffer(modelBytes, options);
  final inputName = session.inputNames.first;
  final outputName = session.outputNames.first; // output fusi U²-Net
  input = OrtValueTensor.createTensorWithDataList(inputFloats, [1, 3, 320, 320]);
  runOptions = OrtRunOptions();
  outputs = session.run(runOptions, {inputName: input}, [outputName]);
  final raw = MaskProcessor.flattenOutput(
    (outputs.first as OrtValueTensor).value,
    320 * 320,
  );
} finally {
  for (final value in outputs ?? const <OrtValue?>[]) {
    value?.release();
  }
  input?.release();
  runOptions?.release();
  session?.release();
  options?.release();
  env.release();
}
```

**Kenapa:** env/session bersifat per-isolate, jadi dibuat dan dilepas di
isolate yang sama. Nama input/output diambil dari model agar tidak rusak bila
model diganti. Thread dibatasi 2 agar hemat di HP lama. `finally` mencegah
kebocoran memori native saat error.

**Hasil:** mask mentah 320×320 terbaca, atau error bertipe dengan tahap jelas.

---

## Langkah 10 — Post-processing mask

Di `features/remove_bg/domain/mask_processor.dart`:

1. Normalisasi min–max (aman `NaN`, infinity, dan `max == min`).
2. Sigmoid lembut untuk kontras.
3. Upscale bilinear ke resolusi gambar.
4. Erode 1 px (buang halo warna latar).
5. Box blur 1 px (haluskan tepi).
6. Buang pulau kecil dengan **BFS iteratif** memakai `Int32List`.

**Kenapa:** keluaran mentah model bertepi kasar dan kadang bernoda. BFS
iteratif menghindari stack overflow pada gambar besar, dan semua operasi
memakai typed data agar hemat memori.

**Hasil:** mask alpha 0–255 seukuran gambar, siap dikomposisikan.

---

## Langkah 11 — Layar hasil, slider, dan kuas manual

- Slider sebelum/sesudah di atas latar kotak-kotak netral (`CheckerBackground`).
- Pilihan latar: Transparan, Merah, Biru, Putih, Abu, Hitam, Mint.
- Kuas Hapus/Pulihkan + undo/redo. Riwayat menyimpan daftar goresan, bukan
  bitmap.
- Radius kuas disimpan sebagai **fraksi lebar gambar**, dan koordinat goresan
  dinormalisasi terhadap area gambar yang benar-benar tampil (`BoxFit.contain`),
  bukan seluruh kotak widget.

**Kenapa:** menyimpan bitmap penuh di tiap undo menghabiskan memori. Normalisasi
terhadap area gambar membuat kuas tetap pas meski gambar berletterbox.

**Hasil:** pengguna bisa merapikan hasil dengan tepat.

---

## Langkah 12 — Ekspor, izin, dan berbagi

- PNG transparan, atau dikomposisikan dengan warna latar solid.
- Simpan ke galeri dengan `gal`:
  - `Gal.hasAccess()` lalu `Gal.requestAccess()`.
  - `name` **tanpa** ekstensi (gal menambahkan sendiri).
  - Pesan izin dibedakan: Android 13+ "Foto dan video", Android 10–12
    "Foto/Media", Android 9 ke bawah "Penyimpanan".
- Bagikan dengan `share_plus` memakai file sementara dari `path_provider`.
- Semua kegagalan menampilkan SnackBar dengan aksi **Salin detail**.

Manifest perlu:

```xml
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"
    android:maxSdkVersion="29" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
```

**Kenapa:** izin penyimpanan berbeda per versi Android. File sementara harus
benar-benar ada sebelum dibagikan.

**Hasil:** alur pilih → proses → rapikan → simpan/bagikan lengkap.

---

## Langkah 13 — Error yang terlihat dan layar Diagnostik

Semua kegagalan menjadi `RemoveBgException`:

```dart
enum RemoveBgStage {
  pick, decode, loadModel, createSession, preprocess,
  inference, parseOutput, postprocess, compose, export,
}
```

UI error menampilkan tahap, pesan ramah, **Coba lagi**, **Pilih foto lain**, dan
**Salin detail error**.

`main.dart` memasang `FlutterError.onError`,
`PlatformDispatcher.instance.onError`, dan `runZonedGuarded`, semuanya menulis
log dengan tag `JQ`.

Layar **Pengaturan → Diagnostik** menjalankan:

1. File model ada + ukuran.
2. Byte model bisa dimuat.
3. Library native ONNX tersedia (sesuai ABI).
4. Sesi dibuat di isolate.
5. Inferensi dummy 320×320.
6. Post-process mask dummy.

Plus ABI, versi Android, dan versi aplikasi. Ada tombol **Salin hasil
diagnostik**.

**Kenapa:** tanpa ini, kegagalan di HP hanya terlihat sebagai spinner lalu
kembali ke layar awal.

**Hasil:** pengguna bisa mengirim bukti error yang spesifik.

---

## Langkah 14 — Ikon launcher dan splash

1. Siapkan `assets/icon/icon.png`, `icon_foreground.png` (transparan, logo
   ±60% kanvas), dan `icon_monochrome.png` — semuanya 1024×1024.
2. Placeholder bisa dibuat dengan `python tool/generate_icons.py`.
3. Konfigurasi di `pubspec.yaml`:

   ```yaml
   flutter_launcher_icons:
     android: true
     ios: false
     image_path: "assets/icon/icon.png"
     adaptive_icon_background: "#2563EB"
     adaptive_icon_foreground: "assets/icon/icon_foreground.png"
     adaptive_icon_monochrome: "assets/icon/icon_monochrome.png"
     min_sdk_android: 23
   ```

4. Jalankan:

   ```bash
   dart run flutter_launcher_icons
   ```

5. Samakan warna splash dengan latar ikon di
   `android/app/src/main/res/values/colors.xml` (`splash_background`), lalu
   pastikan `launch_background.xml` dan `styles.xml` memakainya.

**Kenapa:** ikon adaptive butuh foreground transparan agar tidak terpotong di
berbagai bentuk launcher. Splash yang sewarna menghindari kedipan.

**Hasil:** ikon `mipmap-*` + `mipmap-anydpi-v26/ic_launcher.xml` terbentuk dan
nama aplikasi tetap `JQ' Tools`.

---

## Langkah 15 — Build rilis

```bash
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

Hasil:

| File | ABI | Ukuran |
|---|---|---|
| `app-arm64-v8a-release.apk` | arm64-v8a | ±35 MB |
| `app-armeabi-v7a-release.apk` | armeabi-v7a | ±28 MB |

Tidak ada APK x86_64 karena ONNX Runtime 1.4.1 tidak menyediakannya.

**Kenapa:** `--split-per-abi` membuat APK lebih kecil. Membatasi target platform
mencegah APK tanpa library native.

**Hasil:** APK siap dipasang di HP ARM.

---

## Langkah 16 — Verifikasi

```bash
dart format .
flutter analyze     # 0 masalah
flutter test        # semua lulus
```

Di HP:

1. Pasang APK arm64-v8a.
2. Buka **Pengaturan → Diagnostik**, semua harus **Lulus**.
3. Uji alur: pilih foto → proses → geser slider → kuas → ganti latar →
   simpan → bagikan.
4. Jika gagal, salin detail error / hasil diagnostik dan cek log:

   ```bash
   adb logcat | grep -iE "flutter|onnx|JQ"
   ```

**Catatan Windows:** jika path proyek mengandung apostrof (`JQ'Tools`),
`flutter test` gagal karena Flutter menulis path ke file Dart tanpa escape.
Jalankan lewat junction tanpa apostrof:

```powershell
New-Item -ItemType Junction -Path C:\laragon\www\jq_tools_test -Target "C:\laragon\www\JQ'Tools"
cd C:\laragon\www\jq_tools_test
flutter test
```

**Hasil:** bukti analyze/test dan (bila ada perangkat) hasil uji manual.

---

## Langkah 17 — Menambah tool baru

Ikuti bagian 10 di `AGENTS.md`: buat folder fitur, daftarkan di
`tools_registry.dart`, tambah route, pakai widget dari `core/`, tulis tes untuk
logika di `domain/`.

**Ide tool berikutnya (ringan, offline):** kompres gambar, resize/crop, konversi
format, pembuat pas foto, pemindai dokumen sederhana.
