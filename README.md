# JQ' Tools 🛠️

**JQ' Tools** adalah aplikasi mobile berbasis Flutter yang menyediakan kumpulan alat bantu produktivitas cerdas, super ringan, gratis, dan berjalan **100% offline di perangkat (on-device)** tanpa server, tanpa API key, tanpa iklan, dan tanpa pelacakan data.

---

## 🌟 Fitur Utama: AI Remove Background

Alat penghapus latar belakang foto otomatis menggunakan model AI deep-learning langsung di HP:

- **100% On-Device & Privat:** Foto kamu tidak pernah diunggah ke internet/server manapun. Aman untuk dokumen pribadi dan pas foto.
- **Model Ringan (U²-Net Small):** Menggunakan model `u2netp.onnx` (~4.5 MB) berlisensi Apache 2.0 yang dioptimalkan untuk perangkat mobile.
- **Hasil Rapi Langsung dari AI (Auto Post-Processing):**
  - **Bilinear Upscaling:** Memperbesar mask AI ke resolusi asli foto.
  - **Anti-Halo Erosi (1 px):** Mengikis tepian untuk menghilangkan sisa warna latar belakang asli.
  - **Soft Box Blur (1 px):** Menghaluskan tepi objek agar potongan tampak natural dan tidak bergerigi.
  - **Island Removal:** Otomatis membersihkan bercak/noda kecil yang terpisah dari objek utama.
- **Kuas Manual (Hapus & Pulihkan):** Rapikan bagian detail secara manual dengan kuas interaktif. Sistem undo/redo menyimpan riwayat goresan secara vektor sehingga hemat memori dan tidak membuat HP lama macet.
- **Slider Perbandingan Interaktif:** Geser garis pemisah sebelum/sesudah secara langsung di atas pola catur transparan.
- **Ganti Warna Latar Belakang:** Pilihan warna instan untuk pas foto (Merah, Biru, Putih, Abu, Hitam, Mint) atau simpan sebagai PNG transparan murni.
- **Ekspor & Berbagi:** Simpan langsung ke galeri foto perangkat atau bagikan ke WhatsApp, Telegram, dll.

---

## 🎨 Desain & Performa

- **Skeuomorphism Cerah:** Estetika timbul realistis dengan gradasi lembut dan pencahayaan ganda yang bersih dan elegan.
- **Animasi Native Ringan:**
  - `WordReveal`: Judul muncul per kata mengikuti pergerakan scroll layar.
  - `PressEffect`: Respon skala halus saat tombol atau kartu ditekan.
  - `BouncingScrollPhysics`: Scroll inersial khas aplikasi mobile tanpa library JavaScript berat.
- **Mode Hemat (Low Power Mode):** Sakelar di bagian atas layar untuk mematikan animasi bertingkat dan menyederhanakan bayangan, menjaga performa tetap 60 FPS di HP spesifikasi rendah.
- **Isolate Architecture:** Semua proses berat (decode gambar, inferensi model, dan pengolahan piksel) dieksekusi di *background Isolate*, menjamin antarmuka pengguna (UI) tidak pernah mengalami *freeze* atau *lag*.

---

## 📱 Cara Download & Install di Android

Kamu dapat mengunduh file installer **APK** yang sudah siap pakai langsung dari tab **[Releases](https://github.com/)** pada repository ini:

| File APK | Keterangan | Rekomendasi |
|---|---|---|
| `app-arm64-v8a-release.apk` | Arsitektur 64-bit | **Gunakan ini** untuk hampir semua HP Android modern (keluaran 2017 ke atas). |
| `app-armeabi-v7a-release.apk` | Arsitektur 32-bit | Khusus untuk HP Android model lama. |
| `app-x86_64-release.apk` | Arsitektur x86_64 | Untuk emulator Android di PC / laptop. |

### Langkah Pemasangan di HP:
1. Buka halaman **Releases** di browser HP kamu.
2. Unduh file `.apk` sesuai jenis perangkat (disarankan `app-arm64-v8a-release.apk`).
3. Buka file yang selesai diunduh, lalu pilih **Install**.
4. Jika muncul peringatan keamanan, aktifkan opsi **"Izinkan instalasi dari sumber ini"** (*Allow from this source*).

---

## 💻 Panduan Pengembangan (Untuk Pengembang)

### Prasyarat:
- [Flutter SDK](https://flutter.dev/) (versi 3.29+ / stable terbaru)
- Android SDK (minSdk: 23 / Android 6.0+)
- Java JDK 11 atau 17

### Menjalankan Proyek:
```bash
# 1. Clone repository
git clone https://github.com/<username>/jq_tools.git
cd jq_tools

# 2. Pasang dependensi
flutter pub get

# 3. Jalankan di perangkat atau emulator (Debug Mode)
flutter run

# 4. Ukur performa di HP lama (Profile Mode)
flutter run --profile
```

### Menjalankan Pengujian (Unit & Widget Tests):
```bash
flutter test
```

### Membangun APK Rilis:
```bash
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```
File APK rilis akan otomatis tersedia di folder `build/app/outputs/flutter-apk/`.

---

## 🧩 Menambah Tool Baru (Extensible Registry)

Aplikasi ini dirancang dengan arsitektur modular. Untuk menambahkan fitur tool baru:
1. Buat folder fitur di `lib/features/<nama_tool>/` dengan subfolder `data/`, `domain/`, dan `presentation/`.
2. Daftarkan metadata tool di [lib/core/tools_registry.dart](lib/core/tools_registry.dart):
   ```dart
   ToolItem(
     id: 'nama_tool',
     name: 'Nama Tool',
     description: 'Deskripsi singkat fungsi tool.',
     icon: Icons.ikon_pilihan,
     route: '/route-tool',
     accentColor: AppColors.primary,
     isAvailable: true,
   )
   ```
3. Tambahkan rute halaman di [lib/app/router.dart](lib/app/router.dart). Tool akan langsung tampil secara otomatis di halaman utama!

---

## 📄 Lisensi & Atribusi

- **Kode Aplikasi:** Berlisensi bebas untuk pengembangan internal JQ' Tools.
- **Model AI (U²-Net):** Model `u2netp.onnx` dilisensikan di bawah **Apache License 2.0** oleh Xuebin Qin et al. Informasi atribusi model tersimpan di [docs/models.md](docs/models.md).
