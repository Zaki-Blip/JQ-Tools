/// Tahap pipeline yang bisa gagal. Dipakai untuk memberi pesan yang jelas.
enum RemoveBgStage {
  pick,
  decode,
  loadModel,
  createSession,
  preprocess,
  inference,
  parseOutput,
  postprocess,
  compose,
  export,
}

extension RemoveBgStageInfo on RemoveBgStage {
  String get label {
    return switch (this) {
      RemoveBgStage.pick => 'Pilih gambar',
      RemoveBgStage.decode => 'Baca gambar',
      RemoveBgStage.loadModel => 'Muat model AI',
      RemoveBgStage.createSession => 'Siapkan mesin AI',
      RemoveBgStage.preprocess => 'Siapkan input AI',
      RemoveBgStage.inference => 'Proses AI',
      RemoveBgStage.parseOutput => 'Baca hasil AI',
      RemoveBgStage.postprocess => 'Rapikan hasil',
      RemoveBgStage.compose => 'Gabungkan gambar',
      RemoveBgStage.export => 'Simpan / bagikan',
    };
  }

  String get friendlyMessage {
    return switch (this) {
      RemoveBgStage.pick =>
        'Gambar tidak bisa dipilih. Coba lagi atau pilih foto lain.',
      RemoveBgStage.decode =>
        'Gambar tidak bisa dibaca. Gunakan foto JPG atau PNG.',
      RemoveBgStage.loadModel =>
        'Model AI tidak ditemukan di aplikasi. Pasang ulang APK.',
      RemoveBgStage.createSession =>
        'Mesin AI gagal disiapkan di perangkat ini. Cek Diagnostik.',
      RemoveBgStage.preprocess =>
        'Gagal menyiapkan gambar untuk AI. Coba foto lain.',
      RemoveBgStage.inference =>
        'AI gagal memproses gambar. Coba foto yang lebih kecil.',
      RemoveBgStage.parseOutput => 'Hasil AI tidak bisa dibaca. Coba lagi.',
      RemoveBgStage.postprocess => 'Gagal merapikan hasil AI. Coba foto lain.',
      RemoveBgStage.compose => 'Gagal menggabungkan hasil dengan gambar asli.',
      RemoveBgStage.export => 'Gagal menyimpan atau membagikan gambar.',
    };
  }
}

/// Error bertipe untuk seluruh pipeline Remove Background.
class RemoveBgException implements Exception {
  const RemoveBgException({
    required this.stage,
    required this.message,
    this.details = '',
  });

  factory RemoveBgException.wrap(
    RemoveBgStage stage,
    Object error,
    StackTrace stack,
  ) {
    return RemoveBgException(
      stage: stage,
      message: stage.friendlyMessage,
      details: '$error\n$stack',
    );
  }

  final RemoveBgStage stage;
  final String message;
  final String details;

  String toTechnicalDetails() {
    final buffer = StringBuffer()
      ..writeln("JQ' Tools - Remove Background")
      ..writeln('Tahap: ${stage.name} (${stage.label})')
      ..writeln('Pesan: $message')
      ..writeln()
      ..writeln('Detail teknis:')
      ..write(details.isEmpty ? '(tidak ada detail)' : details);
    return buffer.toString();
  }

  @override
  String toString() => 'RemoveBgException(${stage.name}): $message';
}
