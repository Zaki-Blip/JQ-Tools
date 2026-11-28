# Model AI — JQ' Tools

## 1. U²-Net Small (u2netp)

- **File**: `assets/models/u2netp.onnx`
- **Ukuran**: ~4.57 MB (4,574,861 bytes)
- **Tujuan**: On-device salient object detection / background removal (segmentasi objek latar transparan).
- **Format**: ONNX (Open Neural Network Exchange).
- **Ukuran Input**: 1 × 3 × 320 × 320 (Float32, RGB NCHW, normalisasi mean: [0.485, 0.456, 0.406], std: [0.229, 0.224, 0.225]).
- **Output**: 1 × 1 × 320 × 320 probability mask (Float32).
- **Lisensi Asli**: Apache License 2.0 (U-2-Net / Xuebin Qin et al., https://github.com/xuebinqin/U-2-Net).
- **Catatan Rilis**: Pastikan mencantumkan atribusi lisensi Apache 2.0 sebelum rilis aplikasi ke publik atau toko aplikasi.
