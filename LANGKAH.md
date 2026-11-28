# LANGKAH.md — Panduan membangun JQ' Tools

Tiap langkah berisi **apa yang dikerjakan**, **kenapa**, dan **hasil akhirnya**.
Kerjakan berurutan. Aturan lengkap ada di `AGENTS.md`.

---

## Langkah 1 — Siapkan Flutter dan buat proyek

```bash
flutter doctor
flutter create --org com.jq --project-name jq_tools --platforms android .
```

**Kenapa:** `flutter doctor` memastikan SDK, Android toolchain, dan emulator/HP siap. Membatasi `--platforms android` menjaga proyek tetap kecil; iOS bisa ditambah nanti.

Atur di `android/app/build.gradle`: `minSdk = 23`. Ubah nama tampilan di `AndroidManifest.xml` menjadi `JQ' Tools`.

**Hasil:** proyek kosong yang bisa dijalankan dengan `flutter run`.

---

## Langkah 2 — Pasang dependency

```bash
flutter pub add flutter_riverpod go_router flutter_animate
flutter pub add image_picker gal share_plus path_provider
flutter pub add onnxruntime image
```

**Kenapa:**
- `flutter_riverpod`: state management ringan dan mudah dites.
- `go_router`: navigasi antar tool.
- `flutter_animate`: pengganti Motion untuk animasi masuk dan efek.
- `onnxruntime`: menjalankan model AI di HP tanpa internet.
- `image`: operasi piksel (blur, erode) yang dijalankan di isolate.

Gunakan `flutter pub add` supaya versi yang kompatibel dipilih otomatis. Jika `onnxruntime` bermasalah di perangkat tertentu, alternatifnya `tflite_flutter`.

**Hasil:** `pubspec.yaml` terisi dan `flutter pub get` sukses.

---

## Langkah 3 — Susun struktur folder

Buat folder sesuai bagian 5 di `AGENTS.md` (`app/`, `core/`, `features/`, `assets/`).

**Kenapa:** tiap tool hidup di foldernya sendiri. Dengan begitu menambah fitur baru nanti tidak merusak fitur lama.

Daftarkan aset di `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/models/
    - assets/textures/
  fonts:
    - family: JQDisplay
      fonts:
        - asset: assets/fonts/JQDisplay-Bold.ttf
```

**Hasil:** kerangka proyek rapi, siap diisi.

---

## Langkah 4 — Design system skeuomorphism cerah

Buat di `core/theme/`: token warna, `ThemeData`, dan widget `SkeuoCard`, `SkeuoButton`.

Contoh dekorasi tombol timbul:

```dart
BoxDecoration skeuoRaised(Color base) => BoxDecoration(
  borderRadius: BorderRadius.circular(18),
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color.lerp(base, Colors.white, .35)!, base],
  ),
  border: Border.all(color: Colors.white.withOpacity(.7), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x33000000), offset: Offset(3, 4), blurRadius: 8),
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-2, -2), blurRadius: 5),
  ],
);
```

**Kenapa:** skeuomorphism terlihat nyata lewat cahaya dan bayangan. Dua shadow sudah cukup untuk efek timbul, dan lebih ringan daripada banyak lapisan blur. Dengan widget reusable, gaya konsisten di seluruh app dan perubahan cukup dilakukan di satu tempat.

**Hasil:** tombol dan kartu timbul yang bisa dipakai di semua layar.

---

## Langkah 5 — Animasi: efek tekan, masuk, dan judul per kata

### 5a. Efek tekan (pengganti hover)

```dart
class PressEffect extends StatefulWidget {
  const PressEffect({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  State<PressEffect> createState() => _PressEffectState();
}

class _PressEffectState extends State<PressEffect> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapUp: (_) => setState(() => _down = false),
    onTapCancel: () => setState(() => _down = false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _down ? .96 : 1,
      duration: const Duration(milliseconds: 90),
      child: widget.child,
    ),
  );
}
```

**Kenapa:** layar sentuh tidak punya hover, jadi umpan balik visual diberikan saat ditekan.

### 5b. Animasi masuk

```dart
card.animate().fadeIn(duration: 350.ms).slideY(begin: .08, end: 0);
```

Untuk daftar tool, beri jeda bertingkat dengan `interval: 60.ms`.

### 5c. Judul muncul per kata saat di-scroll

```dart
class WordReveal extends StatefulWidget {
  const WordReveal({super.key, required this.text, required this.controller, this.style});
  final String text;
  final ScrollController controller;
  final TextStyle? style;
  @override
  State<WordReveal> createState() => _WordRevealState();
}

class _WordRevealState extends State<WordReveal> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Hitung ulang sekali setelah frame pertama, agar judul yang sudah
    // terlihat di layar langsung tampil tanpa menunggu scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  double _progress() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return 0;
    final top = box.localToGlobal(Offset.zero).dy;
    final h = MediaQuery.sizeOf(context).height;
    // 0 saat judul baru masuk dari bawah (85% layar), 1 saat tiba di ±45% layar
    return ((h * .85 - top) / (h * .4)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.text.split(' ');
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (_, __) {
          final p = _progress();
          return Wrap(
            key: _key,
            spacing: 8,
            children: [
              for (var i = 0; i < words.length; i++)
                _word(words[i], (p * words.length - i).clamp(0.0, 1.0)),
            ],
          );
        },
      ),
    );
  }

  Widget _word(String w, double t) => Opacity(
    opacity: t,
    child: Transform.translate(
      offset: Offset(0, (1 - t) * 18),
      child: Text(w, style: widget.style),
    ),
  );
}
```

**Kenapa:** ini padanan ScrollTrigger. Progres scroll (0–1) dibagi rata ke tiap kata, sehingga kata muncul satu per satu mengikuti jari. Tidak butuh library, dan sangat ringan karena hanya mengubah opacity dan posisi.

Pakai `MediaQuery.disableAnimations` untuk menampilkan judul langsung (tanpa animasi) bila pengguna mematikan animasi sistem.

**Hasil:** layar Home dengan judul per kata, kartu tool yang masuk bertahap, dan tombol yang responsif saat ditekan.

---

## Langkah 6 — Layar Home dan registry tool

Buat `core/tools_registry.dart` berisi daftar tool (id, nama, ikon, route). Home menampilkan daftar itu dalam `CustomScrollView` dengan `SkeuoCard`.

**Kenapa:** dengan registry, menambah tool baru cukup mendaftar satu entri, tanpa mengubah layar Home.

**Hasil:** Home yang otomatis menampilkan semua tool, saat ini baru "Remove Background".

---

## Langkah 7 — Pilih gambar dan siapkan input model

1. Ambil gambar dengan `image_picker`.
2. Decode sekaligus kecilkan lewat `dart:ui`:

```dart
final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320, targetHeight: 320);
```

3. Ubah piksel ke float, normalisasi dengan mean `[0.485, 0.456, 0.406]` dan std `[0.229, 0.224, 0.225]`, susun format NCHW.

**Kenapa:** model hanya menerima ukuran tetap (U²-Net: 320×320). Mengecilkan saat decode jauh lebih hemat memori daripada memuat foto 12 MP penuh lalu mengecilkannya. Ukuran input mengikuti model; jika kamu ganti model, ikuti ukuran inputnya.

**Hasil:** tensor input siap dipakai, gambar asli tetap disimpan terpisah untuk komposisi akhir.

---

## Langkah 8 — Jalankan model di isolate

1. Salin model ke `assets/models/u2netp.onnx` (cek lisensi sebelum dipakai).
2. Buat `RemoveBgEngine` di `features/remove_bg/data/`.
3. Jalankan seluruh proses (preprocess → inference → postprocess) lewat `Isolate.run` atau isolate yang hidup selama layar aktif. Buat session model **di dalam** isolate itu.

**Kenapa:** inference memakan CPU. Bila dijalankan di main isolate, UI akan macet, dan ini yang paling terasa di HP lama. Isolate menjaga UI tetap mulus. Session tidak bisa dibagi antar isolate, jadi dibuat di dalamnya dan dipakai ulang agar model tidak dimuat berkali-kali.

**Hasil:** mask hasil prediksi (nilai 0–1) tanpa UI yang membeku. Tampilkan progress indicator selama proses.

---

## Langkah 9 — Post-processing agar hasil rapi langsung dari AI

Di `features/remove_bg/domain/` buat fungsi murni (mudah dites):

1. Normalisasi min–max dan kontras lembut pada mask.
2. Upscale mask ke resolusi gambar asli (bilinear).
3. Blur kecil 1–2 px pada alpha untuk tepi halus.
4. Erode 1 px untuk membuang halo warna latar.
5. Buang noda kecil yang terpisah dari objek utama.
6. Terapkan mask sebagai alpha ke gambar asli.

**Kenapa:** keluaran mentah model biasanya bertepi kasar dan kadang ada bercak. Langkah ini membuat hasil terlihat rapi tanpa pengguna perlu mengedit. Karena fungsi murni, bisa dites dengan mask buatan.

**Hasil:** gambar dengan latar transparan yang sudah bersih.

---

## Langkah 10 — Layar hasil dan rapikan manual

- Tampilkan perbandingan sebelum/sesudah (slider) di atas latar kotak-kotak transparan.
- Kuas **Hapus** dan **Pulihkan** bekerja pada layer mask lewat `CustomPainter`.
- Undo/redo menyimpan **daftar goresan** (titik + ukuran + mode), lalu mask dirender ulang dari daftar itu.

**Kenapa:** menyimpan bitmap penuh di tiap undo menghabiskan memori. Daftar goresan jauh lebih kecil, cocok untuk perangkat lama.

**Hasil:** pengguna bisa menyempurnakan sedikit bagian yang kurang pas.

---

## Langkah 11 — Ekspor

- **Simpan PNG transparan** ke galeri (`gal`).
- **Share** lewat `share_plus`.
- Opsi ganti latar (warna polos/gambar) sebelum ekspor.

**Kenapa:** PNG menjaga transparansi; JPG akan mengisi latar dengan warna solid.

**Hasil:** alur lengkap pilih → proses → rapikan → simpan/bagikan.

---

## Langkah 12 — Optimasi untuk HP lama

- Uji dengan `flutter run --profile` dan buka DevTools (Performance).
- Tambahkan `RepaintBoundary` pada bagian yang sering berubah.
- Terapkan **mode hemat**: kurangi stagger, matikan efek sekunder, pakai shadow tunggal bila FPS turun.
- Pastikan gambar besar di-decode dengan `targetWidth` agar tidak boros memori.

**Kenapa:** debug mode jauh lebih lambat dan menipu; profile mode mendekati kondisi nyata. Skeuomorphism rawan berat karena shadow, jadi perlu dikontrol.

**Hasil:** app yang tetap mulus di perangkat dengan RAM kecil.

---

## Langkah 13 — Build rilis

```bash
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

**Kenapa:** `--split-per-abi` menghasilkan APK terpisah per arsitektur CPU sehingga ukurannya lebih kecil. Obfuscate dan split-debug-info memperkecil dan mengamankan kode.

**Hasil:** APK siap dibagikan atau diunggah ke toko aplikasi.

---

## Langkah 14 — Menambah tool baru

Ikuti bagian 10 di `AGENTS.md`: buat folder fitur, daftarkan di `tools_registry.dart`, pakai widget dari `core/`, tulis tes untuk logika di `domain/`.

**Kenapa:** pola yang sama untuk setiap tool membuat app tetap rapi dan mudah dirawat saat fiturnya bertambah.

**Ide tool berikutnya (ringan, offline):** kompres gambar, resize/crop, konversi format, pembuat pas foto, pemindai dokumen sederhana.
