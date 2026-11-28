import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/features/remove_bg/domain/remove_bg_exception.dart';

void main() {
  group('RemoveBgException (Tugas A)', () {
    test('setiap tahap punya label dan pesan ramah berbahasa Indonesia', () {
      for (final stage in RemoveBgStage.values) {
        expect(stage.label.trim(), isNotEmpty);
        expect(stage.friendlyMessage.trim(), isNotEmpty);
        expect(stage.friendlyMessage, isNot(contains('Exception')));
      }
    });

    test('wrap menyimpan stage, pesan, error asli, dan stack trace', () {
      final origin = StateError('model hilang');
      final wrapped = RemoveBgException.wrap(
        RemoveBgStage.createSession,
        origin,
        StackTrace.current,
      );

      expect(wrapped.stage, RemoveBgStage.createSession);
      expect(wrapped.message, RemoveBgStage.createSession.friendlyMessage);
      expect(wrapped.details, contains('model hilang'));
      expect(wrapped.details.trim(), isNotEmpty);
    });

    test('detail teknis memuat tahap dan pesan untuk disalin', () {
      const error = RemoveBgException(
        stage: RemoveBgStage.inference,
        message: 'AI gagal memproses gambar.',
        details: 'OrtSession.run: boom',
      );
      final text = error.toTechnicalDetails();

      expect(text, contains("JQ' Tools - Remove Background"));
      expect(text, contains('Tahap: inference'));
      expect(text, contains(RemoveBgStage.inference.label));
      expect(text, contains('AI gagal memproses gambar.'));
      expect(text, contains('OrtSession.run: boom'));
    });
  });
}
