import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassMaterialize', () {
    testWidgets(
      'uses LiquidGlassVisibility without wrapping glass in Opacity',
      (tester) async {
        await tester.pumpWidget(
          harness(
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
          harness(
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
      },
    );

    testWidgets('collapses scale and blur under Reduce Motion', (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.4,
      );
      addTearDown(controller.dispose);

      double? observedSigma;
      double? observedOpacity;
      await tester.pumpWidget(
        harness(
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

    testWidgets('applies blur and opacity only to inner content, never glass', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapApp(
          const GlassMaterializeContentScope(
            contentOpacity: 0.5,
            contentSigma: 3.0,
            child: GlassContainer(
              surfaceStyle: GlassSurfaceStyle.glass,
              child: Text('Hello Glass'),
            ),
          ),
          highContrast: false,
        ),
      );

      expect(find.byType(ImageFiltered), findsOneWidget);
      final contentOpacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('Hello Glass'),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(contentOpacity.opacity, 0.5);
      final outerOpacities = find.ancestor(
        of: find.byType(LiquidGlass),
        matching: find.byType(Opacity),
      );
      expect(outerOpacities, findsNothing);
    });
  });

  group('GlassScrollEdgeEffect', () {
    testWidgets('renders zero blur/scrim at offset 0 and ramps on scroll', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        harness(
          child: GlassScrollEdgeEffect(
            fadeBottom: false,
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, index) =>
                  SizedBox(height: 60, child: Text('Row $index')),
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

    testWidgets(
      'shows bottom feather immediately when content overflows at offset 0',
      (tester) async {
        await tester.pumpWidget(
          harness(
            child: GlassScrollEdgeEffect(
              fadeTop: false,
              fadeBottom: true,
              child: ListView.builder(
                itemCount: 40,
                itemBuilder: (_, index) =>
                    SizedBox(height: 60, child: Text('Row $index')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsWidgets);
      },
    );

    testWidgets('degrades to soft blur-free edge under reduceTransparency', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        harness(
          theme: const GlassThemeData(reduceTransparency: true),
          child: GlassScrollEdgeEffect(
            fadeBottom: false,
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, index) =>
                  SizedBox(height: 60, child: Text('Row $index')),
            ),
          ),
        ),
      );

      controller.jumpTo(40);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });

  group('Reduce Transparency across overlays and thumbs', () {
    testWidgets('mounts zero LiquidGlass or BackdropFilter widgets', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapApp(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassContainer(width: 120, height: 44, child: Text('Card')),
              const GlassLensThumb(
                lensProgress: 1.0,
                shape: LiquidRoundedSuperellipse(borderRadius: 12),
                restingColor: CupertinoColors.white,
              ),
              GlassContextMenu(
                actions: [
                  GlassContextMenuAction(
                    child: const Text('Copy'),
                    onPressed: () {},
                  ),
                ],
                child: const SizedBox(
                  width: 120,
                  height: 44,
                  child: Center(child: Text('Hold')),
                ),
              ),
              Builder(
                builder: (ctx) => GlassButton(
                  label: 'Open Dialog',
                  onTap: () => GlassDialog.show<void>(
                    context: ctx,
                    title: 'Opaque Dialog',
                    actions: [
                      GlassDialogAction(
                        label: 'Done',
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Builder(
                builder: (ctx) => GlassButton(
                  label: 'Open Sheet',
                  onTap: () => GlassModalSheet.show<void>(
                    context: ctx,
                    builder: (_) => const SizedBox(
                      height: 120,
                      child: Center(child: Text('Opaque Sheet')),
                    ),
                  ),
                ),
              ),
            ],
          ),
          reduceTransparency: true,
        ),
      );

      expect(find.byType(LiquidGlass), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.longPress(find.text('Hold'));
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlass), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlass), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlass), findsNothing);
      await tester.drag(find.text('Opaque Sheet'), const Offset(0, 180));
      await tester.pumpAndSettle();
    });
  });
}
