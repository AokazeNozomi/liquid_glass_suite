import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

void main() {
  group('GlassPresets', () {
    test('regular and clear match ios27 curves with zero dispersion and respond to tintAmount', () {
      final regDark0 = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.chrome,
        tintAmount: 0.0,
      );
      final regDarkMid = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.chrome,
        tintAmount: 0.5,
      );
      final regDark1 = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.chrome,
        tintAmount: 1.0,
      );

      expect(
        regDark0.settings,
        LiquidGlassSettings.ios27Regular(
          brightness: Brightness.dark,
          tintAmount: 0.0,
        ),
      );
      expect(regDark0.appearance, LiquidGlassAppearance.ios27RegularDark());
      expect(regDark0.settings.dispersion, 0.0);
      expect(regDarkMid.settings.frost, greaterThan(regDark0.settings.frost));
      expect(regDark1.settings.frost, greaterThan(regDarkMid.settings.frost));

      final clear0 = GlassPresets.resolve(
        brightness: Brightness.light,
        profile: GlassOpticalProfile.clear,
        role: GlassSurfaceRole.chrome,
        tintAmount: 0.0,
      );
      final clear1 = GlassPresets.resolve(
        brightness: Brightness.light,
        profile: GlassOpticalProfile.clear,
        role: GlassSurfaceRole.chrome,
        tintAmount: 1.0,
      );
      expect(clear0.settings, LiquidGlassSettings.ios27Clear(tintAmount: 0.0));
      expect(clear0.appearance, LiquidGlassAppearance.ios27Clear());
      expect(clear0.settings.dispersion, 0.0);
      expect(clear0.settings.refractionFitsShape, isFalse);
      expect(clear0.settings.frost, 0.0);
      expect(clear1.settings.frost, greaterThan(clear0.settings.frost));
    });

    test('clearLens stays identical across clear and regular profiles', () {
      final a = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.clear,
        role: GlassSurfaceRole.clearLens,
      );
      final b = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.clearLens,
      );
      expect(a, b);
      expect(a.settings.frost, 0.0);
      expect(a.settings.refractionHeight, 12.0);
      expect(a.settings.refractionAmount, 28.0);
      expect(a.settings.refractionFitsShape, isFalse);
      expect(a.settings.dispersion, -0.06);
      expect(a.settings.highlight, 0.65);
    });

    test(
      'tintOverride blends opaque colors and preserves translucent alpha',
      () {
        const opaque = Color(0xFF0A84FF);
        const translucent = Color(0x55FF3B30);
        final darkOpaque = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.clear,
          tintOverride: opaque,
        );
        final lightOpaque = GlassPresets.resolve(
          brightness: Brightness.light,
          profile: GlassOpticalProfile.clear,
          tintOverride: opaque,
        );
        final keptAlpha = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.clear,
          tintOverride: translucent,
        );
        expect(darkOpaque.appearance.tint.a, closeTo(0.84, 0.005));
        expect(lightOpaque.appearance.tint.a, closeTo(0.90, 0.005));
        expect(keptAlpha.appearance.tint.a, closeTo(translucent.a, 0.005));
        expect(darkOpaque.opaqueFillColor.a, 1.0);
        expect(lightOpaque.opaqueFillColor.a, 1.0);
        expect(keptAlpha.opaqueFillColor.a, 1.0);
      },
    );

    test('highContrast strengthens contour and border', () {
      final normal = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        highContrast: false,
      );
      final hc = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        highContrast: true,
      );
      expect(hc.borderWidth, 1.0);
      expect(normal.borderWidth, 0.5);
      expect(
        hc.settings.contourStrength,
        greaterThan(normal.settings.contourStrength),
      );
      expect(hc.appearance.tint, normal.appearance.tint);
    });

    test('opaqueFillColor varies per role and brightness', () {
      final chromeDark = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.chrome,
      );
      final sheetLight = GlassPresets.resolve(
        brightness: Brightness.light,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.sheet,
      );
      expect(chromeDark.opaqueFillColor.a, 1.0);
      expect(sheetLight.opaqueFillColor.a, 1.0);
      expect(chromeDark.opaqueFillColor, isNot(sheetLight.opaqueFillColor));
    });
  });
}
