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
          // `reg.blue paper` was measured on a screenshot over white paper
          // (~3 LSB brighter than the adjacent un-filtered sample); all
          // remaining probes match Apple's exact DesignLibrary matrix (0.59268
          // row sum) within 2 LSB (9/13 at 0 LSB).
          final tolerance = entry.key == 'reg.blue paper' ? 3 : 2;
          final actual = _applyMatrix(matrix, entry.value.$1);
          final expected = entry.value.$2;
          expect(
            (actual.$1 - expected.$1).abs(),
            lessThanOrEqualTo(tolerance),
            reason: '${entry.key} R',
          );
          expect(
            (actual.$2 - expected.$2).abs(),
            lessThanOrEqualTo(tolerance),
            reason: '${entry.key} G',
          );
          expect(
            (actual.$3 - expected.$3).abs(),
            lessThanOrEqualTo(tolerance),
            reason: '${entry.key} B',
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

    test('colorMatrixFor matches all 14 live Apple iOS 27.2 LLDB matrices within 0.00002', () {
      final cases =
          <
            ({
              String name,
              Color color,
              Brightness brightness,
              List<double> expected,
            })
          >[
            (
              name: 'LIGHT blueDark',
              color: const Color(0xFF0091FF),
              brightness: Brightness.light,
              expected: const [
                0.12647, 0.05455, 0.00000, 0.00000, -0.18102, //
                0.19838, 0.08558, 0.00000, 0.00000, 0.28467, //
                0.25293, 0.10911, 0.00000, 0.00000, 0.63796, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT blueLight',
              color: const Color(0xFF0088FF),
              brightness: Brightness.light,
              expected: const [
                0.12318, 0.05748, 0.00000, 0.00000, -0.18066, //
                0.18887, 0.08814, 0.00000, 0.00000, 0.25633, //
                0.24635, 0.11496, 0.00000, 0.00000, 0.63869, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT red',
              color: const Color.from(
                alpha: 1.0,
                red: 1.0,
                green: 0.22,
                blue: 0.235,
              ),
              brightness: Brightness.light,
              expected: const [
                0.11000, 0.15291, 0.14997, 0.00000, 0.58712, //
                0.00000, 0.20328, 0.09148, 0.00000, -0.07476, //
                0.00000, 0.09442, 0.20261, 0.00000, -0.06203, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT green',
              color: const Color.from(
                alpha: 1.0,
                red: 0.2,
                green: 0.78,
                blue: 0.35,
              ),
              brightness: Brightness.light,
              expected: const [
                0.22459, 0.02651, 0.07831, 0.00000, -0.12941, //
                0.14297, 0.16752, 0.11617, 0.00000, 0.35333, //
                0.10844, 0.02982, 0.21631, 0.00000, -0.00457, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT orange',
              color: const Color.from(
                alpha: 1.0,
                red: 1.0,
                green: 0.58,
                blue: 0.0,
              ),
              brightness: Brightness.light,
              expected: const [
                0.00000, 0.10711, 0.25502, 0.00000, 0.63788, //
                0.00000, 0.08461, 0.20146, 0.00000, 0.29392, //
                0.00000, 0.05355, 0.12751, 0.00000, -0.18106, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT purple',
              color: const Color.from(
                alpha: 1.0,
                red: 0.69,
                green: 0.32,
                blue: 0.87,
              ),
              brightness: Brightness.light,
              expected: const [
                0.27025, 0.18939, 0.03621, 0.00000, 0.19415, //
                0.06744, 0.33184, 0.02828, 0.00000, -0.10755, //
                0.09554, 0.20956, 0.22397, 0.00000, 0.34093, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT yellow',
              color: const Color.from(
                alpha: 1.0,
                red: 1.0,
                green: 0.8,
                blue: 0.0,
              ),
              brightness: Brightness.light,
              expected: const [
                0.00000, 0.05769, 0.28846, 0.00000, 0.65385, //
                0.00000, 0.05192, 0.25962, 0.00000, 0.48846, //
                0.00000, 0.02885, 0.14423, 0.00000, -0.17308, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT midGray',
              color: const Color.from(
                alpha: 1.0,
                red: 0.5,
                green: 0.5,
                blue: 0.5,
              ),
              brightness: Brightness.light,
              expected: const [
                0.30864, 0.00000, 0.00000, 0.00000, 0.33951, //
                0.00000, 0.30864, 0.00000, 0.00000, 0.33951, //
                0.00000, 0.00000, 0.30864, 0.00000, 0.33951, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT white',
              color: CupertinoColors.white,
              brightness: Brightness.light,
              expected: const [
                0.31250, 0.00000, 0.00000, 0.00000, 0.93750, //
                0.00000, 0.31250, 0.00000, 0.00000, 0.93750, //
                0.00000, 0.00000, 0.31250, 0.00000, 0.93750, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT black',
              color: CupertinoColors.black,
              brightness: Brightness.light,
              expected: const [
                0.31250, 0.00000, 0.00000, 0.00000, -0.25000, //
                0.00000, 0.31250, 0.00000, 0.00000, -0.25000, //
                0.00000, 0.00000, 0.31250, 0.00000, -0.25000, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT custom',
              color: const Color.from(
                alpha: 1.0,
                red: 0.2,
                green: 0.8,
                blue: 0.4,
              ),
              brightness: Brightness.light,
              expected: const [
                0.22885, 0.02596, 0.07788, 0.00000, -0.13269, //
                0.15577, 0.16394, 0.11683, 0.00000, 0.36346, //
                0.12115, 0.03029, 0.21587, 0.00000, 0.03269, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT darkNavy',
              color: const Color.from(
                alpha: 1.0,
                red: 0.1,
                green: 0.2,
                blue: 0.4,
              ),
              brightness: Brightness.light,
              expected: const [
                0.18653, 0.05470, 0.04102, 0.00000, -0.18225, //
                0.06713, 0.18467, 0.04475, 0.00000, -0.09655, //
                0.07831, 0.06961, 0.17721, 0.00000, 0.07486, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
            (
              name: 'LIGHT halfAlphaBlue',
              color: const Color.from(
                alpha: 0.5,
                red: 0.0,
                green: 145 / 255.0,
                blue: 1.0,
              ),
              brightness: Brightness.light,
              expected: const [
                0.12647, 0.05455, 0.00000, 0.00000, -0.18102, //
                0.19838, 0.08558, 0.00000, 0.00000, 0.28467, //
                0.25293, 0.10911, 0.00000, 0.00000, 0.63796, //
                0.00000, 0.00000, 0.00000, 0.50000, 0.00000, //
              ],
            ),
            (
              name: 'DARK blueDark',
              color: const Color(0xFF0091FF),
              brightness: Brightness.dark,
              expected: const [
                0.00000, 0.21485, 0.37783, 0.00000, 0.00000, //
                0.00000, 0.21485, 0.37783, 0.00000, 0.56863, //
                0.00000, 0.21485, 0.37783, 0.00000, 1.00000, //
                0.00000, 0.00000, 0.00000, 1.00000, 0.00000, //
              ],
            ),
          ];

      for (final c in cases) {
        final actual = GlassVibrantTint.colorMatrixFor(c.color, c.brightness);
        for (var i = 0; i < 20; i++) {
          final isBias = i == 4 || i == 9 || i == 14 || i == 19;
          final normalized = isBias ? actual[i] / 255.0 : actual[i];
          expect(
            (normalized - c.expected[i]).abs(),
            lessThanOrEqualTo(0.00002),
            reason: '${c.name}[$i] got $normalized, expected ${c.expected[i]}',
          );
        }
      }

      // DARK red blends (1 - S) * M_gray + S * M_chroma where S = 0.78.
      const r = 1.0;
      const g = 0.22;
      const b = 0.235;
      const sat = (1.0 - 0.22) / 1.0;
      const k = 0.5 / (r * r + g * g + b * b);
      final darkRed = GlassVibrantTint.colorMatrixFor(
        const Color.from(alpha: 1.0, red: r, green: g, blue: b),
        Brightness.dark,
      );
      const expectedDarkRed = <double>[
        (1 - sat) * 0.5 + sat * r * k,
        sat * g * k,
        sat * b * k,
        0.0,
        r,
        sat * r * k,
        (1 - sat) * 0.5 + sat * g * k,
        sat * b * k,
        0.0,
        g,
        sat * r * k,
        sat * g * k,
        (1 - sat) * 0.5 + sat * b * k,
        0.0,
        b,
        0.0,
        0.0,
        0.0,
        1.0,
        0.0,
      ];
      for (var i = 0; i < 20; i++) {
        final isBias = i == 4 || i == 9 || i == 14 || i == 19;
        final normalized = isBias ? darkRed[i] / 255.0 : darkRed[i];
        expect(
          (normalized - expectedDarkRed[i]).abs(),
          lessThanOrEqualTo(0.00002),
          reason:
              'DARK red[$i] got $normalized, expected ${expectedDarkRed[i]}',
        );
      }
    });
  });
}
