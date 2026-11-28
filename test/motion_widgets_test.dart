import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/core/motion/press_effect.dart';
import 'package:jq_tools/core/motion/word_reveal.dart';

void main() {
  group('Motion Widgets Tests', () {
    testWidgets('PressEffect scales down on tap down and restores on tap up', (
      WidgetTester tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PressEffect(
                onTap: () => tapped = true,
                child: const SizedBox(width: 100, height: 100),
              ),
            ),
          ),
        ),
      );

      // Pastikan ada AnimatedScale
      expect(find.byType(AnimatedScale), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PressEffect)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // AnimatedScale berubah saat ditekan
      final animatedScaleDown = tester.widget<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(animatedScaleDown.scale, 0.98);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final animatedScaleUp = tester.widget<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(animatedScaleUp.scale, 1.0);
      expect(tapped, isTrue);
    });

    testWidgets('WordReveal renders all words in text', (
      WidgetTester tester,
    ) async {
      final controller = ScrollController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              controller: controller,
              child: WordReveal(
                text: 'Koleksi Alat Pintar',
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Koleksi'), findsOneWidget);
      expect(find.text('Alat'), findsOneWidget);
      expect(find.text('Pintar'), findsOneWidget);
    });
  });
}
