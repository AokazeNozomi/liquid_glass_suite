import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassContainer & GlassButton family', () {
    testWidgets(
      'GlassContainer renders shader-free DecoratedBox in solid mode',
      (tester) async {
        await tester.pumpWidget(
          harness(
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
      },
    );

    testWidgets(
      'GlassContainer renders opaque surface without LiquidGlass under reduceTransparency',
      (tester) async {
        await tester.pumpWidget(
          harness(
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
      },
    );

    testWidgets('GlassContainer renders LiquidGlass inside GlassLayer', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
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

    testWidgets(
      'GlassButton, GlassButton.custom, GlassIconButton handle taps',
      (tester) async {
        var taps = 0;
        var customTaps = 0;
        var iconTaps = 0;

        await tester.pumpWidget(
          harness(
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
      },
    );

    testWidgets(
      'disabled GlassButton applies 0.42 foreground alpha to text and icon',
      (tester) async {
        await tester.pumpWidget(
          harness(
            child: const GlassLayer(
              fake: true,
              child: GlassButton(
                label: 'Disabled',
                icon: Icon(CupertinoIcons.lock),
                enabled: false,
                onTap: null,
              ),
            ),
          ),
        );

        final textStyle = tester.widget<Text>(find.text('Disabled')).style;
        final defaultText = tester
            .widget<DefaultTextStyle>(
              find
                  .ancestor(
                    of: find.text('Disabled'),
                    matching: find.byType(DefaultTextStyle),
                  )
                  .first,
            )
            .style;
        final effectiveColor = textStyle?.color ?? defaultText.color;
        expect(effectiveColor?.a, closeTo(0.42, 0.02));
        final iconTheme = tester.widget<IconTheme>(
          find
              .ancestor(
                of: find.byIcon(CupertinoIcons.lock),
                matching: find.byType(IconTheme),
              )
              .first,
        );
        expect(iconTheme.data.color?.a, closeTo(0.42, 0.02));
      },
    );

    testWidgets(
      'GlassButtonGroup shares one glass capsule and dispatches taps',
      (tester) async {
        var shareCount = 0;
        var deleteCount = 0;

        await tester.pumpWidget(
          harness(
            child: GlassLayer(
              fake: true,
              child: GlassButtonGroup(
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
      },
    );

    testWidgets(
      'plain style uses compact horizontal padding while filled keeps 16pt',
      (tester) async {
        await tester.pumpWidget(
          harness(
            child: GlassLayer(
              fake: true,
              child: Column(
                children: [
                  GlassButton(
                    label: 'plain',
                    style: GlassButtonStyle.plain,
                    onTap: () {},
                  ),
                  GlassButton(
                    label: 'filled',
                    style: GlassButtonStyle.filled,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        final plainPad = tester.widget<Padding>(
          find
              .ancestor(of: find.text('plain'), matching: find.byType(Padding))
              .first,
        );
        final filledPad = tester.widget<Padding>(
          find
              .ancestor(of: find.text('filled'), matching: find.byType(Padding))
              .first,
        );
        expect(
          plainPad.padding.resolve(TextDirection.ltr).horizontal / 2,
          lessThanOrEqualTo(8.0),
        );
        expect(
          filledPad.padding.resolve(TextDirection.ltr).horizontal / 2,
          16.0,
        );
      },
    );

    testWidgets(
      'InheritedGlassButtonStyle renders plain buttons with foregroundColor and no inner GlassContainer',
      (tester) async {
        await tester.pumpWidget(
          harness(
            brightness: Brightness.light,
            child: InheritedGlassButtonStyle(
              style: GlassButtonStyle.plain,
              foregroundColor: CupertinoColors.white,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassIconButton(
                    icon: const Icon(CupertinoIcons.checkmark),
                    semanticLabel: 'Done',
                    onPressed: () {},
                  ),
                  GlassButton(label: 'Apply', onTap: () {}),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(GlassContainer), findsNothing);
        final iconTheme = tester.widget<IconTheme>(
          find
              .ancestor(
                of: find.byIcon(CupertinoIcons.checkmark),
                matching: find.byType(IconTheme),
              )
              .first,
        );
        expect(iconTheme.data.color, CupertinoColors.white);
        final labelStyle = tester
            .widget<DefaultTextStyle>(
              find
                  .ancestor(
                    of: find.text('Apply'),
                    matching: find.byType(DefaultTextStyle),
                  )
                  .first,
            )
            .style;
        expect(labelStyle.color, CupertinoColors.white);
      },
    );
  });
}
