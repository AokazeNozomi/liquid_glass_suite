import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

(int r, int g, int b) _applyMatrix(
  List<double> matrix,
  (int r, int g, int b) bg,
) {
  int eval(int row) {
    final i = row * 5;
    final value =
        matrix[i] * bg.$1 +
        matrix[i + 1] * bg.$2 +
        matrix[i + 2] * bg.$3 +
        matrix[i + 4];
    return value.round().clamp(0, 255);
  }

  return (eval(0), eval(1), eval(2));
}

void _expectWithin2Lsb(
  (int r, int g, int b) actual,
  (int r, int g, int b) expected,
  String label,
) {
  expect(
    (actual.$1 - expected.$1).abs(),
    lessThanOrEqualTo(2),
    reason: '$label R',
  );
  expect(
    (actual.$2 - expected.$2).abs(),
    lessThanOrEqualTo(2),
    reason: '$label G',
  );
  expect(
    (actual.$3 - expected.$3).abs(),
    lessThanOrEqualTo(2),
    reason: '$label B',
  );
}

void main() {
  group('GlassVibrantTint', () {
    test(
      'colorMatrixFor matches measured iOS 27.2 dark probes within 2 LSB',
      () {
        final matrix = GlassVibrantTint.colorMatrixFor(
          GlassColors.dark.accent,
          Brightness.dark,
        );
        const probes = <String, ((int, int, int), (int, int, int))>{
          'reg.blue ink': ((31, 31, 31), (19, 164, 255)),
          'reg.blue cyan': ((91, 178, 178), (107, 252, 255)),
          'reg.blue paper': ((181, 181, 181), (110, 255, 255)),
          'clr.blue cyan': ((134, 227, 227), (135, 255, 255)),
          'clr.blue paper': ((255, 255, 255), (151, 255, 255)),
          'tab.home ink': ((10, 10, 10), (6, 151, 255)),
          'tab.home cyan': ((40, 146, 146), (87, 232, 255)),
          'tab.home paper': ((143, 143, 143), (85, 230, 255)),
          'tab.home spec': ((181, 99, 81), (52, 197, 255)),
          'tab.min cyan': ((93, 182, 182), (107, 252, 255)),
          'card.clk ink': ((32, 32, 32), (19, 164, 255)),
          'card.clk cyan': ((73, 143, 143), (85, 230, 255)),
          'card.clk paper': ((121, 122, 122), (72, 217, 255)),
        };
        for (final entry in probes.entries) {
          _expectWithin2Lsb(
            _applyMatrix(matrix, entry.value.$1),
            entry.value.$2,
            entry.key,
          );
        }
      },
    );

    test(
      'colorMatrixFor matches measured iOS 27.2 light probes within 2 LSB',
      () {
        final matrix = GlassVibrantTint.colorMatrixFor(
          GlassColors.light.accent,
          Brightness.light,
        );
        const probes = <String, ((int, int, int), (int, int, int))>{
          'light tab': ((240, 174, 159), (0, 126, 242)),
          'light reg': ((154, 234, 234), (0, 116, 228)),
          'light clr': ((134, 227, 227), (0, 111, 222)),
        };
        for (final entry in probes.entries) {
          _expectWithin2Lsb(
            _applyMatrix(matrix, entry.value.$1),
            entry.value.$2,
            entry.key,
          );
        }
      },
    );

    testWidgets(
      'mounts un-grouped BackdropFilter on live glass and zero under fallbacks',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassVibrantTint(
              color: GlassColors.dark.accent,
              child: const Icon(CupertinoIcons.house_fill),
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));
        expect(tester.takeException(), isNull);

        for (final scenario
            in <({bool reduceTransparency, bool enabled, Color color})>[
              (
                reduceTransparency: true,
                enabled: true,
                color: GlassColors.dark.accent,
              ),
              (
                reduceTransparency: false,
                enabled: false,
                color: GlassColors.dark.accent,
              ),
              (
                reduceTransparency: false,
                enabled: true,
                color: GlassColors.dark.accent.withValues(alpha: 0.7),
              ),
            ]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              GlassVibrantTint(
                color: scenario.color,
                enabled: scenario.enabled,
                child: const Icon(CupertinoIcons.house_fill),
              ),
              rootBrightness: Brightness.dark,
              theme: GlassThemeData(
                brightness: Brightness.dark,
                reduceTransparency: scenario.reduceTransparency,
              ),
            ),
          );
          expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
          final theme = tester
              .widget<IconTheme>(
                find
                    .ancestor(
                      of: find.byIcon(CupertinoIcons.house_fill),
                      matching: find.byType(IconTheme),
                    )
                    .first,
              )
              .data;
          expect(theme.color, scenario.color);
        }
      },
    );

    testWidgets('handles zero-size child and light/dark modes cleanly', (
      tester,
    ) async {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassVibrantTint(
              color: brightness == Brightness.dark
                  ? GlassColors.dark.accent
                  : GlassColors.light.accent,
              child: const SizedBox.shrink(),
            ),
            rootBrightness: brightness,
            theme: GlassThemeData(brightness: brightness),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
      'falls back cleanly to ColorFilterLayer without BackdropFilterLayer for compositing children',
      (tester) async {
        final compositingChildren =
            <String, ({Widget child, int expectedBackdrops})>{
              'RepaintBoundary': (
                child: const RepaintBoundary(
                  child: Icon(CupertinoIcons.house_fill),
                ),
                expectedBackdrops: 0,
              ),
              'Opacity': (
                child: const Opacity(
                  opacity: 0.75,
                  child: Icon(CupertinoIcons.house_fill),
                ),
                expectedBackdrops: 0,
              ),
              // Outer GlassVibrantTint sees a compositing child and skips its own
              // BackdropFilterLayer; only the inner non-compositing Icon pushes one.
              'nested GlassVibrantTint': (
                child: GlassVibrantTint(
                  color: GlassColors.dark.accent,
                  child: const Icon(CupertinoIcons.house_fill),
                ),
                expectedBackdrops: 1,
              ),
            };

        for (final entry in compositingChildren.entries) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              GlassVibrantTint(
                color: GlassColors.dark.accent,
                child: entry.value.child,
              ),
              rootBrightness: Brightness.dark,
              theme: const GlassThemeData(brightness: Brightness.dark),
            ),
          );
          expect(tester.takeException(), isNull, reason: entry.key);
          expect(
            tester.layers.whereType<BackdropFilterLayer>(),
            hasLength(entry.value.expectedBackdrops),
            reason: '${entry.key} pushed unexpected BackdropFilterLayer count',
          );
          expect(
            tester.layers.whereType<ColorFilterLayer>(),
            isNotEmpty,
            reason: '${entry.key} must fall back to ColorFilterLayer',
          );
        }

        // Dynamic toggle between non-compositing and compositing child.
        var useCompositing = false;
        late StateSetter setState;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setter) {
                setState = setter;
                return GlassVibrantTint(
                  color: GlassColors.dark.accent,
                  child: useCompositing
                      ? const RepaintBoundary(
                          child: Icon(CupertinoIcons.house_fill),
                        )
                      : const Icon(CupertinoIcons.house_fill),
                );
              },
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));

        setState(() => useCompositing = true);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
        expect(tester.layers.whereType<ColorFilterLayer>(), hasLength(1));

        setState(() => useCompositing = false);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));
      },
    );

    testWidgets(
      'GlassVibrantTint.fill uses BackdropFilterLayer on live glass and DecoratedBox on fallbacks',
      (tester) async {
        final radius = BorderRadius.circular(12);
        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 120,
              height: 36,
              child: GlassVibrantTint.fill(
                color: GlassColors.dark.accent,
                borderRadius: radius,
              ),
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));

        for (final scenario
            in <({bool reduceTransparency, bool enabled, Color color})>[
              (
                reduceTransparency: true,
                enabled: true,
                color: GlassColors.dark.accent,
              ),
              (
                reduceTransparency: false,
                enabled: false,
                color: GlassColors.dark.accent,
              ),
              (
                reduceTransparency: false,
                enabled: true,
                color: const Color(0xB30091FF),
              ),
            ]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              SizedBox(
                width: 120,
                height: 36,
                child: GlassVibrantTint.fill(
                  color: scenario.color,
                  borderRadius: radius,
                  enabled: scenario.enabled,
                ),
              ),
              rootBrightness: Brightness.dark,
              theme: GlassThemeData(
                brightness: Brightness.dark,
                reduceTransparency: scenario.reduceTransparency,
              ),
            ),
          );
          expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
          final box = tester.widget<DecoratedBox>(
            find.descendant(
              of: find.byType(GlassVibrantTint),
              matching: find.byType(DecoratedBox),
            ),
          );
          final decoration = box.decoration as BoxDecoration;
          expect(decoration.color, scenario.color);
          expect(decoration.borderRadius, radius);
        }
      },
    );

    test('colorMatrixFor preserves pure white in light mode', () {
      final matrix = GlassVibrantTint.colorMatrixFor(
        CupertinoColors.white,
        Brightness.light,
      );
      _expectWithin2Lsb(_applyMatrix(matrix, (128, 128, 128)), (
        255,
        255,
        255,
      ), 'pure white light');
    });
  });
}
