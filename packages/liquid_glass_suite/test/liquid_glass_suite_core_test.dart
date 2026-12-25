import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

Widget _harness({
  required Widget child,
  Brightness brightness = Brightness.dark,
  GlassThemeData theme = const GlassThemeData(),
  bool highContrast = false,
  bool disableAnimations = false,
  bool reduceMotion = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 600),
      highContrast: highContrast,
      disableAnimations: disableAnimations,
      reduceMotion: reduceMotion,
    ),
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: GlassTheme(
        data: theme,
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  tearDown(() => GlassRuntime.resetForTesting());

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
        LiquidGlassSettings.ios27Regular(brightness: Brightness.dark, tintAmount: 0.0),
      );
      expect(
        regDark0.appearance,
        LiquidGlassAppearance.ios27RegularDark(),
      );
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
      expect(
        clear0.settings,
        LiquidGlassSettings.ios27Clear(tintAmount: 0.0),
      );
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
      expect(a.settings.dispersion, 0.0);
      expect(a.settings.highlight, 1.0);
    });

    test('tintOverride blends opaque colors and preserves translucent alpha', () {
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
      expect(darkOpaque.appearance.tint.a, closeTo(0.56, 0.005));
      expect(lightOpaque.appearance.tint.a, closeTo(0.80, 0.005));
      expect(keptAlpha.appearance.tint.a, closeTo(translucent.a, 0.005));
      expect(darkOpaque.opaqueFillColor.a, 1.0);
      expect(lightOpaque.opaqueFillColor.a, 1.0);
      expect(keptAlpha.opaqueFillColor.a, 1.0);
    });

    test('highContrast strengthens contour and border independently of reduceTransparency', () {
      final normal = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        highContrast: false,
        reduceTransparency: false,
      );
      final hc = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        highContrast: true,
        reduceTransparency: false,
      );
      expect(hc.borderWidth, 1.0);
      expect(normal.borderWidth, 0.5);
      expect(hc.settings.contourStrength, greaterThan(normal.settings.contourStrength));
      expect(hc.appearance.tint, normal.appearance.tint);
    });

    test('reduceTransparency provides opaque fallback fills per role', () {
      final chromeDark = GlassPresets.resolve(
        brightness: Brightness.dark,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.chrome,
        reduceTransparency: true,
      );
      final sheetLight = GlassPresets.resolve(
        brightness: Brightness.light,
        profile: GlassOpticalProfile.regular,
        role: GlassSurfaceRole.sheet,
        reduceTransparency: true,
      );
      expect(chromeDark.opaqueFillColor.a, 1.0);
      expect(sheetLight.opaqueFillColor.a, 1.0);
      expect(chromeDark.opaqueFillColor, isNot(sheetLight.opaqueFillColor));
    });
  });

  group('GlassTheme, GlassRuntime & InheritedGlassSurfaceStyle', () {
    testWidgets('separates highContrast, reduceTransparency, and reduceMotion flags', (
      tester,
    ) async {
      bool? reduceTransparency;
      bool? highContrast;
      bool? reduceMotion;

      await tester.pumpWidget(
        _harness(
          highContrast: true,
          disableAnimations: false,
          reduceMotion: true,
          child: Builder(
            builder: (context) {
              reduceTransparency = GlassTheme.reduceTransparencyOf(context);
              highContrast = GlassTheme.highContrastOf(context);
              reduceMotion = GlassTheme.reduceMotionOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(reduceTransparency, isFalse);
      expect(highContrast, isTrue);
      expect(reduceMotion, isTrue);

      await tester.pumpWidget(
        _harness(
          highContrast: false,
          disableAnimations: true,
          reduceMotion: false,
          theme: const GlassThemeData(reduceTransparency: true),
          child: Builder(
            builder: (context) {
              reduceTransparency = GlassTheme.reduceTransparencyOf(context);
              highContrast = GlassTheme.highContrastOf(context);
              reduceMotion = GlassTheme.reduceMotionOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(reduceTransparency, isTrue);
      expect(highContrast, isFalse);
      expect(reduceMotion, isTrue);
    });

    testWidgets('brightnessOf resolves from CupertinoApp, MaterialApp, and explicit override', (
      tester,
    ) async {
      Brightness? cupertinoBrightness;
      Brightness? explicitBrightness;

      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.dark),
          home: GlassTheme(
            data: const GlassThemeData(),
            child: Builder(
              builder: (context) {
                cupertinoBrightness = GlassTheme.brightnessOf(context);
                return GlassTheme(
                  data: const GlassThemeData(brightness: Brightness.light),
                  child: Builder(
                    builder: (inner) {
                      explicitBrightness = GlassTheme.brightnessOf(inner);
                      return const SizedBox.shrink();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(cupertinoBrightness, Brightness.dark);
      expect(explicitBrightness, Brightness.light);
    });

    test('GlassRuntime.resetForTesting updates backend state cleanly', () {
      GlassRuntime.resetForTesting(
        backend: GlassRenderBackend.nativeGpu,
      );
      expect(GlassRuntime.backend, GlassRenderBackend.nativeGpu);
      expect(GlassRuntime.isNativeGpuReady, isTrue);
      expect(GlassRuntime.fallbackReason, isNull);

      GlassRuntime.resetForTesting(
        backend: GlassRenderBackend.fakeGlass,
        fallbackReason: 'Missing GPU bundle',
      );
      expect(GlassRuntime.backend, GlassRenderBackend.fakeGlass);
      expect(GlassRuntime.isNativeGpuReady, isFalse);
      expect(GlassRuntime.fallbackReason, 'Missing GPU bundle');
    });
  });

  group('LiquidMorphPhysics & GlassMorphController', () {
    test('open trajectory exhibits J-curve overshoot and metaball blend', () {
      final idle = LiquidMorphPhysics.compute(
        rawValue: 0.0,
        finalDx: 0,
        finalDy: 120,
      );
      final mid = LiquidMorphPhysics.compute(
        rawValue: 0.55,
        finalDx: 0,
        finalDy: 120,
      );
      final settled = LiquidMorphPhysics.compute(
        rawValue: 1.0,
        finalDx: 0,
        finalDy: 120,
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

    test('close trajectory scales platter 1.0 -> 0.20 with recoil and blur', () {
      final start = LiquidMorphPhysics.compute(
        rawValue: 1.0,
        finalDx: 0,
        finalDy: 180,
        isClosing: true,
        elapsedSeconds: 0.0,
      );
      final peak = LiquidMorphPhysics.compute(
        rawValue: 0.45,
        finalDx: 0,
        finalDy: 180,
        isClosing: true,
        elapsedSeconds: 0.183,
      );
      final tail = LiquidMorphPhysics.compute(
        rawValue: 0.0,
        finalDx: 0,
        finalDy: 180,
        isClosing: true,
        elapsedSeconds: 0.55,
        isSettled: true,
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
    });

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

  group('GlassMaterialize', () {
    testWidgets('uses LiquidGlassVisibility without wrapping glass in Opacity', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          child: const GlassMaterialize(
            visible: true,
            child: SizedBox(width: 44, height: 44, child: Text('Chip')),
          ),
        ),
      );

      expect(find.byType(LiquidGlassVisibility), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);
      expect(find.byType(AnimatedOpacity), findsNothing);

      await tester.pumpWidget(
        _harness(
          child: const GlassMaterialize(
            visible: false,
            maintainState: false,
            child: SizedBox(width: 44, height: 44, child: Text('Chip')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('Chip'), findsNothing);
    });

    testWidgets('collapses scale and blur under Reduce Motion', (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.4,
      );
      addTearDown(controller.dispose);

      double? observedSigma;
      double? observedOpacity;
      await tester.pumpWidget(
        _harness(
          disableAnimations: true,
          child: GlassMaterializeTransition(
            animation: controller,
            child: Builder(
              builder: (context) {
                final scope = GlassMaterializeContentScope.of(context);
                observedSigma = scope.sigma;
                observedOpacity = scope.opacity;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(observedSigma, 0.0);
      expect(observedOpacity, closeTo(0.4, 1e-6));
      final transform = tester.widget<Transform>(find.byType(Transform).first);
      expect(transform.transform.getMaxScaleOnAxis(), closeTo(1.0, 1e-6));
    });
  });

  group('GlassScrollEdgeEffect', () {
    testWidgets('renders zero blur/scrim at offset 0 and ramps on scroll', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _harness(
          child: GlassScrollEdgeEffect(
            fadeBottom: false,
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, index) => SizedBox(
                height: 60,
                child: Text('Row $index'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);

      controller.jumpTo(40);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsWidgets);

      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('degrades to soft blur-free edge under reduceTransparency', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _harness(
          theme: const GlassThemeData(reduceTransparency: true),
          child: GlassScrollEdgeEffect(
            fadeBottom: false,
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, index) => SizedBox(
                height: 60,
                child: Text('Row $index'),
              ),
            ),
          ),
        ),
      );

      controller.jumpTo(40);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });

  group('GlassContainer & GlassButton family', () {
    testWidgets('GlassContainer renders shader-free DecoratedBox in solid mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          child: const InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: GlassContainer(
              width: 120,
              height: 44,
              child: Text('Solid Well'),
            ),
          ),
        ),
      );

      expect(find.byType(LiquidGlass), findsNothing);
      expect(find.byType(DecoratedBox), findsWidgets);
      expect(find.text('Solid Well'), findsOneWidget);
    });

    testWidgets('GlassContainer renders opaque surface without LiquidGlass under reduceTransparency', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          theme: const GlassThemeData(reduceTransparency: true),
          child: const GlassContainer(
            width: 120,
            height: 44,
            child: Text('Opaque Surface'),
          ),
        ),
      );

      expect(find.byType(LiquidGlass), findsNothing);
      expect(find.text('Opaque Surface'), findsOneWidget);
    });

    testWidgets('GlassContainer renders LiquidGlass inside GlassLayer', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          child: const GlassLayer(
            fake: true,
            child: GlassContainer(
              width: 120,
              height: 44,
              child: Text('Glass Card'),
            ),
          ),
        ),
      );

      expect(find.byType(LiquidGlassLayer), findsOneWidget);
      expect(find.byType(LiquidGlass), findsOneWidget);
      expect(find.text('Glass Card'), findsOneWidget);
    });

    testWidgets('GlassButton, GlassButton.custom, GlassIconButton handle taps', (
      tester,
    ) async {
      var taps = 0;
      var customTaps = 0;
      var iconTaps = 0;

      await tester.pumpWidget(
        _harness(
          child: GlassLayer(
            fake: true,
            child: Column(
              children: [
                GlassButton(label: 'Save', onTap: () => taps++),
                GlassButton.custom(
                  style: GlassButtonStyle.prominent,
                  onTap: () => customTaps++,
                  child: const Text('Create Box'),
                ),
                GlassIconButton(
                  icon: const Icon(CupertinoIcons.lock),
                  tooltip: 'Lock',
                  onPressed: () => iconTaps++,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Create Box'));
      await tester.tap(find.byIcon(CupertinoIcons.lock));
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(customTaps, 1);
      expect(iconTaps, 1);
    });

    testWidgets('GlassButtonGroup.icons shares one glass capsule and dispatches taps', (
      tester,
    ) async {
      var shareCount = 0;
      var deleteCount = 0;

      await tester.pumpWidget(
        _harness(
          child: GlassLayer(
            fake: true,
            child: GlassButtonGroup.icons(
              items: [
                GlassButtonGroupItem(
                  icon: const Icon(CupertinoIcons.share),
                  label: 'Share',
                  onPressed: () => shareCount++,
                ),
                GlassButtonGroupItem(
                  icon: const Icon(CupertinoIcons.delete),
                  label: 'Delete',
                  isSelected: true,
                  onPressed: () => deleteCount++,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(LiquidGlass), findsOneWidget);
      await tester.tap(find.byIcon(CupertinoIcons.share));
      await tester.tap(find.byIcon(CupertinoIcons.delete));
      await tester.pumpAndSettle();

      expect(shareCount, 1);
      expect(deleteCount, 1);
    });
  });
}
