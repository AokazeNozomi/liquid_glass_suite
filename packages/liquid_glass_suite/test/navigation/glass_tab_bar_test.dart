import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

const _items = [
  GlassTabItem(
    icon: Icon(CupertinoIcons.house),
    activeIcon: Icon(CupertinoIcons.house_fill),
    label: 'Home',
  ),
  GlassTabItem(
    icon: Icon(CupertinoIcons.book),
    activeIcon: Icon(CupertinoIcons.book_fill),
    label: 'Library',
    badgeCount: 5,
  ),
  GlassTabItem(
    icon: Icon(CupertinoIcons.gear),
    activeIcon: Icon(CupertinoIcons.gear_solid),
    label: 'Settings',
  ),
];

void main() {
  group('GlassTabBar', () {
    testWidgets(
      'selects tabs by tap and drag with selection feedback inside one BackdropGroup',
      (tester) async {
        var selected = 0;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 390,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: selected,
                  onSelected: (index) => setState(() => selected = index),
                  trailingAction: GlassIconButton(
                    icon: const Icon(CupertinoIcons.search),
                    size: 56,
                    semanticLabel: 'Search',
                    onPressed: () {},
                  ),
                ),
              ),
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        final layers = tester.widgetList<LiquidGlassLayer>(
          find.byType(LiquidGlassLayer),
        );
        expect(layers, isNotEmpty);
        for (final layer in layers) {
          expect(layer.useBackdropGroup, isTrue);
        }

        await tester.tap(find.text('Library'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(feedback.events, [GlassFeedbackKind.selection]);

        feedback.clear();
        await tester.drag(
          find.byType(GlassContainer).first,
          const Offset(140, 0),
        );
        await tester.pumpAndSettle();
        expect(selected, 2);
        expect(feedback.events, [GlassFeedbackKind.selection]);
      },
    );

    testWidgets('mirrors tap hit-testing, drag delta, and thumb in RTL', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        wrapCupertinoApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: selected,
                  onSelected: (index) => setState(() => selected = index),
                ),
              ),
            ),
          ),
        ),
      );

      final barRect = tester.getRect(find.byType(GlassTabBar));
      final thumbAtZero = tester.getRect(find.byType(GlassLensThumb));
      expect(thumbAtZero.center.dx, greaterThan(barRect.center.dx));

      await tester.tapAt(Offset(barRect.left + 30, barRect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 2);

      await tester.tapAt(Offset(barRect.right - 30, barRect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 0);

      await tester.drag(find.byType(GlassTabBar), const Offset(-140, 0));
      await tester.pumpAndSettle();
      expect(selected, greaterThan(0));
    });

    testWidgets(
      'honors reduceMotion, reduceTransparency, and highContrast in pure CupertinoApp',
      (tester) async {
        var selected = 0;
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassTheme(
              data: const GlassThemeData(
                reduceMotion: true,
                reduceTransparency: true,
                highContrast: true,
              ),
              child: StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 360,
                  child: GlassTabBar(
                    items: const [
                      GlassTabItem(
                        icon: Icon(CupertinoIcons.house),
                        label: 'Home',
                      ),
                      GlassTabItem(
                        icon: Icon(CupertinoIcons.bell),
                        label: 'Alerts',
                        badgeCount: 120,
                      ),
                    ],
                    selectedIndex: selected,
                    onSelected: (index) => setState(() => selected = index),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('99+'), findsOneWidget);
        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.bySemanticsLabel('Alerts, 99+ unread'), findsOneWidget);

        await tester.tap(find.text('Alerts'));
        await tester.pump();
        expect(selected, 1);
      },
    );

    testWidgets(
      'uses calibrated translucent selection platter without shadows and primary unselected labels',
      (tester) async {
        for (final brightness in [Brightness.light, Brightness.dark]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              SizedBox(
                width: 390,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
              ),
              rootBrightness: brightness,
              theme: GlassThemeData(brightness: brightness),
            ),
          );
          final thumb = tester.widget<GlassLensThumb>(
            find.byType(GlassLensThumb),
          );
          expect(
            thumb.restingColor,
            brightness == Brightness.dark
                ? const Color(0x30000000)
                : const Color(0x14000000),
          );
          expect(thumb.restingShadows, isEmpty);

          final unselectedLabel = tester.widget<Text>(find.text('Library'));
          final expectedColor = brightness == Brightness.dark
              ? GlassColors.dark.labelPrimary
              : GlassColors.light.labelPrimary;
          expect(unselectedLabel.style?.color, expectedColor);
        }
      },
    );

    testWidgets(
      'supports unbounded horizontal constraints and small borderRadius values',
      (tester) async {
        for (final withTrailing in [false, true]) {
          for (final radius in [4.0, 0.0]) {
            await tester.pumpWidget(
              wrapCupertinoApp(
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: GlassTabBar(
                    items: _items,
                    selectedIndex: 0,
                    onSelected: (_) {},
                    borderRadius: radius,
                    trailingAction: withTrailing
                        ? GlassIconButton(
                            icon: const Icon(CupertinoIcons.search),
                            size: 56,
                            semanticLabel: 'Search',
                            onPressed: () {},
                          )
                        : null,
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'avoids spurious haptic on pan start over inactive tab and syncs back when parent ignores onSelected',
      (tester) async {
        final feedback = RecordingGlassFeedback();
        final calls = <int>[];
        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 360,
              child: GlassTabBar(
                items: _items,
                selectedIndex: 0,
                onSelected: calls.add,
              ),
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        final barRect = tester.getRect(find.byType(GlassTabBar));
        final homeThumbLeft = tester.getRect(find.byType(GlassLensThumb)).left;

        // Small drag (> touch slop) starting on inactive tab 2 must not fire selection feedback.
        final inactiveStart = Offset(barRect.right - 30, barRect.center.dy);
        final smallDrag = await tester.startGesture(inactiveStart);
        await smallDrag.moveBy(const Offset(24, 0));
        await tester.pump();
        expect(feedback.events, isEmpty);
        await smallDrag.up();
        await tester.pumpAndSettle();
        expect(calls, isEmpty);

        // Full drag to tab 2 while parent keeps selectedIndex == 0 must spring back to 0.
        feedback.clear();
        await tester.drag(find.byType(GlassTabBar), const Offset(240, 0));
        await tester.pumpAndSettle();
        expect(calls, [2]);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(homeThumbLeft, 1.5),
        );
        final homeNode = tester.getSemantics(find.bySemanticsLabel('Home'));
        final settingsNode = tester.getSemantics(
          find.bySemanticsLabel('Settings'),
        );
        expect(homeNode.flagsCollection.isSelected, Tristate.isTrue);
        expect(settingsNode.flagsCollection.isSelected, isNot(Tristate.isTrue));
      },
    );

    testWidgets(
      'forces solid surface style inside tab bar, recovers on drag cancel, and follows parent selectedIndex',
      (tester) async {
        GlassSurfaceStyle? capturedStyle;
        var selected = 0;
        late StateSetter updateParent;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                updateParent = setState;
                return SizedBox(
                  width: 360,
                  child: GlassTabBar(
                    items: [
                      GlassTabItem(
                        icon: Builder(
                          builder: (ctx) {
                            capturedStyle = InheritedGlassSurfaceStyle.of(ctx);
                            return const Icon(CupertinoIcons.house);
                          },
                        ),
                        label: 'Home',
                      ),
                      const GlassTabItem(
                        icon: Icon(CupertinoIcons.book),
                        label: 'Library',
                      ),
                      const GlassTabItem(
                        icon: Icon(CupertinoIcons.gear),
                        label: 'Settings',
                      ),
                    ],
                    selectedIndex: selected,
                    onSelected: (index) => setState(() => selected = index),
                  ),
                );
              },
            ),
          ),
        );

        expect(capturedStyle, GlassSurfaceStyle.solid);

        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;
        // Simulate a real post-accept OS pointer cancellation mid-scrub.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassTabBar)),
        );
        await gesture.moveBy(const Offset(24, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(100, 0));
        await tester.pump();
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          greaterThan(initialLeft + 40),
        );
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(selected, 0);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );

        updateParent(() => selected = 2);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          greaterThan(initialLeft + 150),
        );
      },
    );

    testWidgets(
      'handles multi-touch drag handoff cancellation and valid completion',
      (tester) async {
        var selected = 0;
        final calls = <int>[];
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: selected,
                  onSelected: (index) {
                    calls.add(index);
                    setState(() => selected = index);
                  },
                ),
              ),
            ),
          ),
        );

        final center = tester.getCenter(find.byType(GlassTabBar));
        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;

        // Scenario A: p1 lifts, then p2 cancels -> must not commit.
        final p1A = await tester.startGesture(center);
        await p1A.moveBy(const Offset(24, 0));
        await tester.pump();
        final p2A = await tester.startGesture(center + const Offset(10, 0));
        await p2A.moveBy(const Offset(100, 0));
        await tester.pump();
        await p1A.up();
        await tester.pump();
        await p2A.cancel();
        await tester.pumpAndSettle();
        expect(selected, 0);
        expect(calls, isEmpty);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );

        // Scenario B: p1 cancels, then p2 lifts cleanly -> must commit.
        final p1B = await tester.startGesture(center);
        await p1B.moveBy(const Offset(24, 0));
        await tester.pump();
        final p2B = await tester.startGesture(center + const Offset(10, 0));
        await p2B.moveBy(const Offset(100, 0));
        await tester.pump();
        await p1B.cancel();
        await tester.pump();
        await p2B.up();
        await tester.pumpAndSettle();
        expect(selected, greaterThan(0));
        expect(calls, [selected]);
      },
    );
  });
}
