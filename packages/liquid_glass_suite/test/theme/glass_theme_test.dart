import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  tearDown(() => GlassRuntime.resetForTesting());

  group('GlassTheme & GlassColors', () {
    testWidgets(
      'separates highContrast, reduceTransparency, and reduceMotion flags',
      (tester) async {
        bool? reduceTransparency;
        bool? highContrast;
        bool? reduceMotion;

        await tester.pumpWidget(
          harness(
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
          harness(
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
      },
    );

    testWidgets(
      'brightnessOf resolves from CupertinoApp, MaterialApp, and explicit override',
      (tester) async {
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
      },
    );

    testWidgets('colorsOf adapts accent override and Light/Dark palettes', (
      tester,
    ) async {
      late GlassColors dark;
      late GlassColors light;
      late GlassColors custom;
      const override = Color(0xFFFF375F);

      await tester.pumpWidget(
        wrapCupertinoApp(
          Builder(
            builder: (ctx) {
              dark = GlassTheme.colorsOf(ctx);
              return GlassTheme(
                data: const GlassThemeData(accentColor: override),
                child: Builder(
                  builder: (inner) {
                    custom = GlassTheme.colorsOf(inner);
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
          rootBrightness: Brightness.dark,
        ),
      );
      await tester.pumpWidget(
        wrapCupertinoApp(
          Builder(
            builder: (ctx) {
              light = GlassTheme.colorsOf(ctx);
              return const SizedBox.shrink();
            },
          ),
          rootBrightness: Brightness.light,
        ),
      );

      expect(dark.labelPrimary, isNot(equals(light.labelPrimary)));
      expect(custom.accent, equals(override));
    });

    testWidgets(
      'pure CupertinoApp renders core controls, inputs, and overlays without MaterialApp',
      (tester) async {
        await tester.pumpWidget(
          CupertinoApp(
            theme: const CupertinoThemeData(brightness: Brightness.dark),
            home: GlassTheme(
              data: const GlassThemeData(feedback: NoopGlassFeedback()),
              child: CupertinoPageScaffold(
                child: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GlassButton(label: 'Button', onTap: () {}),
                      GlassSwitch(value: true, onChanged: (_) {}),
                      GlassSlider(value: 0.5, onChanged: (_) {}),
                      GlassSegmentedControl(
                        segments: const [
                          GlassSegment(label: 'One'),
                          GlassSegment(label: 'Two'),
                        ],
                        selectedIndex: 0,
                        onSegmentSelected: (_) {},
                      ),
                      const GlassTextField(placeholder: 'Text'),
                      const GlassSearchBar(placeholder: 'Search'),
                      GlassMenu(
                        triggerBuilder: (_, toggle) =>
                            GlassButton(label: 'Menu', onTap: toggle),
                        items: [GlassMenuItem(title: 'Item', onTap: () {})],
                      ),
                      GlassPopover(
                        triggerBuilder: (_, toggle) =>
                            GlassButton(label: 'Popover', onTap: toggle),
                        contentBuilder: (_, close) =>
                            GlassButton(label: 'Close Popover', onTap: close),
                      ),
                      GlassContextMenu(
                        actions: [
                          GlassContextMenuAction(
                            child: const Text('Copy'),
                            onPressed: () {},
                          ),
                        ],
                        child: const SizedBox(
                          height: 44,
                          child: Center(child: Text('Context Target')),
                        ),
                      ),
                      Builder(
                        builder: (ctx) => GlassButton(
                          label: 'Show Dialog',
                          onTap: () => GlassDialog.show<void>(
                            context: ctx,
                            title: 'Cupertino Dialog',
                            actions: [
                              GlassDialogAction(
                                label: 'OK',
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Builder(
                        builder: (ctx) => GlassButton(
                          label: 'Show Sheet',
                          onTap: () => GlassModalSheet.show<void>(
                            context: ctx,
                            builder: (_) => const SizedBox(
                              height: 120,
                              child: Center(child: Text('Cupertino Sheet')),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();
        expect(find.text('Item'), findsOneWidget);
        await tester.tap(find.text('Item'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Cupertino Dialog'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Show Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Cupertino Sheet'), findsOneWidget);
        await tester.drag(find.text('Cupertino Sheet'), const Offset(0, 180));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'scoped dark CupertinoTheme inside light CupertinoApp resolves Brightness.dark in root overlays',
      (tester) async {
        Brightness? menuBrightness;
        Brightness? popoverBrightness;
        Brightness? dialogBrightness;
        Brightness? confirmBrightness;
        Brightness? sheetBrightness;

        await tester.pumpWidget(
          wrapCupertinoApp(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassMenu(
                  triggerBuilder: (_, toggle) =>
                      GlassButton(label: 'Scoped Menu', onTap: toggle),
                  items: [
                    GlassMenuItem(
                      title: 'Inspect',
                      icon: Builder(
                        builder: (ctx) {
                          menuBrightness = GlassTheme.brightnessOf(ctx);
                          return const SizedBox(width: 8, height: 8);
                        },
                      ),
                      onTap: () {},
                    ),
                  ],
                ),
                GlassPopover(
                  triggerBuilder: (_, toggle) =>
                      GlassButton(label: 'Scoped Popover', onTap: toggle),
                  contentBuilder: (ctx, close) {
                    popoverBrightness = GlassTheme.brightnessOf(ctx);
                    return GlassButton(label: 'Close Pop', onTap: close);
                  },
                ),
                Builder(
                  builder: (ctx) => GlassButton(
                    label: 'Scoped Dialog',
                    onTap: () => GlassDialog.show<void>(
                      context: ctx,
                      title: 'Alert',
                      content: Builder(
                        builder: (dCtx) {
                          dialogBrightness = GlassTheme.brightnessOf(dCtx);
                          return const Text('Body');
                        },
                      ),
                      actions: [
                        GlassDialogAction(
                          label: 'Close Dlg',
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
                Builder(
                  builder: (ctx) => GlassButton(
                    label: 'Scoped Confirm',
                    onTap: () => showGlassConfirmationDialog(
                      context: ctx,
                      morphFromRect: const Rect.fromLTWH(200, 200, 24, 24),
                      title: 'Confirm',
                      actions: [
                        GlassConfirmationDialogAction(
                          label: 'Run',
                          icon: Builder(
                            builder: (cCtx) {
                              confirmBrightness = GlassTheme.brightnessOf(cCtx);
                              return const SizedBox(width: 8, height: 8);
                            },
                          ),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                ),
                Builder(
                  builder: (ctx) => GlassButton(
                    label: 'Scoped Sheet',
                    onTap: () => GlassModalSheet.show<void>(
                      context: ctx,
                      builder: (sCtx) {
                        sheetBrightness = GlassTheme.brightnessOf(sCtx);
                        return const SizedBox(
                          height: 120,
                          child: Center(child: Text('Scoped Sheet Body')),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            rootBrightness: Brightness.light,
            scopedBrightness: Brightness.dark,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Scoped Menu'));
        await tester.pumpAndSettle();
        expect(menuBrightness, Brightness.dark);
        await tester.tap(find.text('Inspect'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Scoped Popover'));
        await tester.pumpAndSettle();
        expect(popoverBrightness, Brightness.dark);
        await tester.tap(find.text('Close Pop'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Scoped Dialog'));
        await tester.pumpAndSettle();
        expect(dialogBrightness, Brightness.dark);
        await tester.tap(find.text('Close Dlg'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Scoped Confirm'));
        await tester.pumpAndSettle();
        expect(confirmBrightness, Brightness.dark);
        await tester.tap(find.text('Run'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Scoped Sheet'));
        await tester.pumpAndSettle();
        expect(sheetBrightness, Brightness.dark);
        await tester.drag(find.text('Scoped Sheet Body'), const Offset(0, 180));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'GlassColors.dark uses luminous translucent white labels and GlassContainer overrides Cupertino activeBlue icon color',
      (tester) async {
        expect(GlassColors.dark.labelSecondary.r, greaterThan(0.95));
        expect(GlassColors.dark.labelSecondary.g, greaterThan(0.95));
        expect(GlassColors.dark.labelSecondary.b, greaterThan(0.95));
        expect(GlassColors.dark.labelSecondary.a, greaterThanOrEqualTo(0.55));
        expect(GlassColors.dark.labelTertiary.r, greaterThan(0.95));
        expect(GlassColors.dark.labelTertiary.g, greaterThan(0.95));
        expect(GlassColors.dark.labelTertiary.b, greaterThan(0.95));
        expect(GlassColors.dark.labelTertiary.a, greaterThanOrEqualTo(0.55));

        Color? resolvedIconColor;
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassLayer(
              fake: true,
              child: GlassContainer(
                child: Builder(
                  builder: (ctx) {
                    resolvedIconColor = IconTheme.of(ctx).color;
                    return const Icon(CupertinoIcons.lock);
                  },
                ),
              ),
            ),
            rootBrightness: Brightness.dark,
          ),
        );
        expect(resolvedIconColor, equals(GlassColors.dark.labelPrimary));
        expect(resolvedIconColor, isNot(equals(CupertinoColors.activeBlue)));
      },
    );

    testWidgets(
      'colorsOf honors explicit #0A84FF in Light mode and resolves null to platform defaults',
      (tester) async {
        late GlassColors defaultLight;
        late GlassColors explicitLight;
        late GlassColors defaultDark;

        await tester.pumpWidget(
          wrapCupertinoApp(
            Builder(
              builder: (ctx) {
                defaultLight = GlassTheme.colorsOf(ctx);
                return GlassTheme(
                  data: const GlassThemeData(
                    brightness: Brightness.light,
                    accentColor: Color(0xFF0A84FF),
                  ),
                  child: Builder(
                    builder: (inner) {
                      explicitLight = GlassTheme.colorsOf(inner);
                      return const SizedBox.shrink();
                    },
                  ),
                );
              },
            ),
            rootBrightness: Brightness.light,
          ),
        );
        await tester.pumpWidget(
          wrapCupertinoApp(
            Builder(
              builder: (ctx) {
                defaultDark = GlassTheme.colorsOf(ctx);
                return const SizedBox.shrink();
              },
            ),
            rootBrightness: Brightness.dark,
          ),
        );

        expect(defaultLight.accent, const Color(0xFF0088FF));
        expect(defaultLight.accentLink, const Color(0xFF0088FF));
        expect(explicitLight.accent, const Color(0xFF0A84FF));
        expect(explicitLight.accentLink, const Color(0xFF0A84FF));
        expect(defaultDark.accent, const Color(0xFF0091FF));
        expect(defaultDark.accentLink, const Color(0xFF3DA6FF));

        final hcDark = GlassColors.forBrightness(
          Brightness.dark,
          highContrast: true,
        );
        final hcLight = GlassColors.forBrightness(
          Brightness.light,
          highContrast: true,
        );
        final hcOverride = GlassColors.forBrightness(
          Brightness.dark,
          highContrast: true,
          accentColor: const Color(0xFF0A84FF),
        );
        expect(hcDark.accent, const Color(0xFF409CFF));
        expect(hcDark.accentLink, const Color(0xFF64B8FF));
        expect(hcLight.accent, const Color(0xFF0066CC));
        expect(hcLight.accentLink, const Color(0xFF0066CC));
        expect(hcOverride.accent, const Color(0xFF0A84FF));
        expect(hcOverride.accentLink, const Color(0xFF0A84FF));

        final darkSidebarSpec = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.regular,
          role: GlassSurfaceRole.sidebar,
        );
        final darkChromeSpec = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.regular,
          role: GlassSurfaceRole.chrome,
        );
        final lightSidebarSpec = GlassPresets.resolve(
          brightness: Brightness.light,
          profile: GlassOpticalProfile.regular,
          role: GlassSurfaceRole.sidebar,
        );
        final darkSidebarHighTintSpec = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.regular,
          role: GlassSurfaceRole.sidebar,
          tintAmount: 0.85,
        );
        expect(darkSidebarSpec.settings.tintAmount, 0.0);
        expect(darkSidebarHighTintSpec.settings.tintAmount, 0.85);
        expect(darkChromeSpec.settings.tintAmount, 0.0);
        expect(lightSidebarSpec.settings.tintAmount, 0.0);

        for (final sidebarSpec in [darkSidebarSpec, lightSidebarSpec]) {
          expect(sidebarSpec.settings.refractionAmount, 0.0);
          expect(sidebarSpec.settings.refractionHeight, 0.0);
          expect(sidebarSpec.settings.bevelShadowStrength, 0.0);
        }

        final darkSidebarModel =
            // ignore: experimental_member_use
            darkSidebarSpec.appearance.colorModel.toJson()
                as Map<String, Object?>;
        expect(darkSidebarModel['emissionAlpha'], [0.1, 0.1]);
        expect(darkSidebarModel['transmittance'], [0.4, 0.2]);
        expect(darkSidebarModel['luminanceLift'], [0.0, 0.0]);
        expect(darkSidebarModel['chromaGain'], [0.24, 0.12]);

        final lightSidebarModel =
            // ignore: experimental_member_use
            lightSidebarSpec.appearance.colorModel.toJson()
                as Map<String, Object?>;
        expect(lightSidebarModel['emissionAlpha'], [0.52, 0.78]);
        expect(lightSidebarModel['transmittance'], [0.43, 0.22]);
        expect(lightSidebarModel['luminanceLift'], [0.216, 0.27]);
        expect(lightSidebarModel['chromaGain'], [0.6, 0.38]);

        // ignore: experimental_member_use
        expect(darkChromeSpec.appearance.colorModel.toJson(), 'ios27Dark');
        expect(darkChromeSpec.settings.refractionAmount, greaterThan(0.0));
      },
    );

    test(
      'GlassPresets.resolve uses vivid tint overrides and calibrated clearLens',
      () {
        final lightOverride = GlassPresets.resolve(
          brightness: Brightness.light,
          profile: GlassOpticalProfile.regular,
          tintOverride: const Color(0xFF0088FF),
        );
        final darkOverride = GlassPresets.resolve(
          brightness: Brightness.dark,
          profile: GlassOpticalProfile.regular,
          tintOverride: const Color(0xFF0088FF),
        );
        expect(lightOverride.appearance.tint.a, greaterThanOrEqualTo(0.88));
        expect(darkOverride.appearance.tint.a, greaterThanOrEqualTo(0.82));

        final lens = GlassPresets.resolve(
          brightness: Brightness.light,
          profile: GlassOpticalProfile.regular,
          role: GlassSurfaceRole.clearLens,
        );
        expect(lens.settings.highlight, lessThanOrEqualTo(0.70));
        expect(lens.settings.dispersion, lessThan(0.0));
        expect(lens.settings.frost, 0.0);
      },
    );

    testWidgets(
      'GlassContainer auto-joins BackdropGroup and routes visibility through LiquidGlassVisibility in glass mode',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            BackdropGroup(
              child: const GlassContainer(
                useOwnLayer: true,
                visibility: 0.5,
                child: SizedBox(width: 80, height: 40),
              ),
            ),
          ),
        );

        final layer = tester.widget<LiquidGlassLayer>(
          find.byType(LiquidGlassLayer),
        );
        expect(layer.useBackdropGroup, isTrue);
        expect(find.byType(LiquidGlassVisibility), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byType(LiquidGlass),
            matching: find.byType(Opacity),
          ),
          findsNothing,
        );

        await tester.pumpWidget(
          wrapCupertinoApp(
            const GlassTheme(
              data: GlassThemeData(reduceTransparency: true),
              child: GlassContainer(
                visibility: 0.5,
                child: SizedBox(width: 80, height: 40),
              ),
            ),
          ),
        );

        expect(find.byType(LiquidGlassVisibility), findsNothing);
        expect(find.byType(Opacity), findsOneWidget);
      },
    );

    testWidgets(
      'GlassContainer preserves child State across visibility 0.5 -> 1.0 -> 0.5 in all modes',
      (tester) async {
        for (final mode in ['glass', 'reduceTransparency', 'solid']) {
          final childKey = GlobalKey();
          Future<void> pumpAt(double visibility) {
            return tester.pumpWidget(
              wrapCupertinoApp(
                GlassTheme(
                  data: GlassThemeData(
                    reduceTransparency: mode == 'reduceTransparency',
                  ),
                  child: GlassContainer(
                    useOwnLayer: mode == 'glass',
                    surfaceStyle: mode == 'solid'
                        ? GlassSurfaceStyle.solid
                        : null,
                    visibility: visibility,
                    child: _StatefulProbe(key: childKey),
                  ),
                ),
              ),
            );
          }

          await pumpAt(0.5);
          final initialState = tester.state(find.byKey(childKey));
          if (mode == 'glass') {
            expect(
              find.ancestor(
                of: find.byType(LiquidGlass),
                matching: find.byType(Opacity),
              ),
              findsNothing,
            );
          }

          await pumpAt(1.0);
          expect(tester.state(find.byKey(childKey)), same(initialState));

          await pumpAt(0.5);
          expect(tester.state(find.byKey(childKey)), same(initialState));
        }
      },
    );

    testWidgets(
      'GlassLayer auto-joins BackdropGroup and both GlassLayer and GlassContainer honor useBackdropGroup: false',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            BackdropGroup(
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassLayer(child: SizedBox(width: 40, height: 20)),
                  GlassLayer(
                    useBackdropGroup: false,
                    child: SizedBox(width: 40, height: 20),
                  ),
                  GlassContainer(
                    useOwnLayer: true,
                    useBackdropGroup: false,
                    child: SizedBox(width: 40, height: 20),
                  ),
                ],
              ),
            ),
          ),
        );

        final layers = tester
            .widgetList<LiquidGlassLayer>(find.byType(LiquidGlassLayer))
            .toList();
        expect(layers, hasLength(3));
        expect(layers[0].useBackdropGroup, isTrue);
        expect(layers[1].useBackdropGroup, isFalse);
        expect(layers[2].useBackdropGroup, isFalse);
      },
    );
  });
}

class _StatefulProbe extends StatefulWidget {
  const _StatefulProbe({super.key});

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  @override
  Widget build(BuildContext context) => const SizedBox(width: 80, height: 40);
}
