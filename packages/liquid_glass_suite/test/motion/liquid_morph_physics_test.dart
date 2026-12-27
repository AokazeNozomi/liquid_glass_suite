import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

void main() {
  group('LiquidMorphPhysics & GlassMorphController', () {
    test('open trajectory exhibits J-curve overshoot and metaball blend', () {
      final idle = LiquidMorphPhysics.compute(
        const LiquidMorphInput(rawValue: 0.0, finalDx: 0, finalDy: 120),
      );
      final mid = LiquidMorphPhysics.compute(
        const LiquidMorphInput(rawValue: 0.55, finalDx: 0, finalDy: 120),
      );
      final settled = LiquidMorphPhysics.compute(
        const LiquidMorphInput(rawValue: 1.0, finalDx: 0, finalDy: 120),
      );
      expect(idle.phase, MorphPhase.idle);
      expect(idle.anchorScale, 1.0);
      expect(mid.phase, MorphPhase.travelling);
      expect(mid.blend, greaterThan(0.0));
      expect(mid.pathT, greaterThan(0.55));
      expect(settled.phase, MorphPhase.settled);
      expect(settled.pathT, closeTo(1.0, 1e-6));
      expect(settled.anchorScale, 0.0);
    });

    test(
      'close trajectory scales platter 1.0 -> 0.20 with recoil and blur',
      () {
        final start = LiquidMorphPhysics.compute(
          const LiquidMorphInput(
            rawValue: 1.0,
            finalDx: 0,
            finalDy: 180,
            isClosing: true,
            elapsedSeconds: 0.0,
          ),
        );
        final peak = LiquidMorphPhysics.compute(
          const LiquidMorphInput(
            rawValue: 0.45,
            finalDx: 0,
            finalDy: 180,
            isClosing: true,
            elapsedSeconds: 0.183,
          ),
        );
        final tail = LiquidMorphPhysics.compute(
          const LiquidMorphInput(
            rawValue: 0.0,
            finalDx: 0,
            finalDy: 180,
            isClosing: true,
            elapsedSeconds: 0.55,
            isSettled: true,
          ),
        );
        expect(start.platterScale, closeTo(1.0, 1e-6));
        expect(peak.platterScale, closeTo(0.20 + 0.80 * 0.45, 1e-6));
        expect(peak.triggerPushDy, lessThan(0.0));
        expect(peak.triggerImpactScale, lessThan(1.0));
        expect(peak.contentBlurSigma, greaterThan(0.0));
        expect(peak.contentOpacity, lessThan(1.0));
        expect(tail.platterScale, closeTo(0.20, 1e-6));
        expect(tail.isPlatterActive, isFalse);
        expect(tail.triggerWidthProgress, closeTo(1.0, 1e-6));
      },
    );

    testWidgets('GlassMorphController opens, closes, and resets cleanly', (
      tester,
    ) async {
      final controller = GlassMorphController(
        vsync: const TestVSync(),
        speed: MorphSpeed.fast,
      );
      addTearDown(controller.dispose);

      expect(controller.isShowing, isFalse);
      controller.open();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.isShowing, isTrue);
      expect(controller.value, greaterThan(0.5));

      controller.close();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.isClosing, isTrue);
      expect(controller.value, closeTo(0.0, 0.05));

      controller.reset();
      expect(controller.value, 0.0);
      expect(controller.isShowing, isFalse);
      expect(controller.isClosing, isFalse);
    });
  });
}
