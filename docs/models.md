# Model AI — JQ' Tools

## 1. U²-Net Small (u2netp)

| Item | Nilai |
|---|---|
| File | `assets/models/u2netp.onnx` |
| Ukuran | 4.574.861 byte (±4,36 MB) |
| SHA-256 | `309C8469258DDA742793DCE0EBEA8E6DD393174F89934733ECC8B14C76F4DDD8` |
| Format | ONNX (protobuf), dibuat dengan PyTorch 1.9 |
| Input | `input.1`, bentuk `1 × 3 × 320 × 320`, Float32, RGB, NCHW |
| Normalisasi input | mean `[0.485, 0.456, 0.406]`, std `[0.229, 0.224, 0.225]` |
| Output | 7 output; **output pertama** adalah peta saliency terfusi, `1 × 1 × 320 × 320` Float32 (0–1) |
| Lisensi | **Apache License 2.0** |

### Tujuan

Segmentasi objek utama (salient object detection) untuk menghapus latar
belakang foto. Mask dipakai sebagai alpha channel gambar asli.

### Sumber & atribusi

Model merupakan U²-Net Small dari proyek **U-2-Net**:

- Penulis: Xuebin Qin, Zichen Zhang, Chenyang Ma, Muhammad Umar Farooq,
  Zhicheng Wang, Jie Li, Xiangyang Luo, Xin Geng, Chao Zhang.
- Repositori: <https://github.com/xuebinqin/U-2-Net>
- Makalah: *U²-Net: Going Deeper with Nested U-Structure for Salient Object
  Detection*, Pattern Recognition 2020.
- Lisensi: Apache License 2.0 —
  <https://www.apache.org/licenses/LICENSE-2.0>

Kutipan yang disarankan:

> Xuebin Qin, Zichen Zhang, Chenyang Ma, Muhammad Umar Farooq, Zhicheng Wang,
> Jie Li, Xiangyang Luo, Xin Geng, and Chao Zhang. "U²-Net: Going Deeper with
> Nested U-Structure for Salient Object Detection." Pattern Recognition,
> 106:107404, 2020.

### Catatan rilis

- Atribusi Apache 2.0 **wajib** disertakan saat APK didistribusikan.
- Jangan mengganti model tanpa memperbarui tabel di atas, ukuran, hash, dan
  nama input/output di `RemoveBgEngine`.
- Jika file model diganti, jalankan `test/model_asset_test.dart` dan layar
  Diagnostik untuk memastikan model terbaca dan inference berhasil.
- File model tidak boleh berupa halaman HTML error, pointer Git LFS, atau file
  teks. Ukuran minimal yang diterima aplikasi adalah 1 MB.

## 2. Cara memeriksa file model

```bash
# Linux / macOS / Git Bash
stat -c '%s bytes' assets/models/u2netp.onnx
sha256sum assets/models/u2netp.onnx

# Windows PowerShell
(Get-Item assets/models/u2netp.onnx).Length
(Get-FileHash assets/models/u2netp.onnx -Algorithm SHA256).Hash
```
