import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
      'uses exact Apple _UITabSelectionView backdrop blur and matrix without softLight or shadows',
      (tester) async {
        const expectedDarkMatrix = <double>[
          1.12980, -0.23610, -0.02370, 0.0, -0.07000 * 255.0, //
          -0.07010, 0.96400, -0.02380, 0.0, -0.07000 * 255.0, //
          -0.07020, -0.23600, 1.17620, 0.0, -0.07000 * 255.0, //
          0.0, 0.0, 0.0, 1.0, 0.0, //
        ];
        const expectedLightMatrix = <double>[
          1.18510, -0.05020, -0.00500, 0.0, -0.20000 * 255.0, //
          -0.01490, 1.14990, -0.00510, 0.0, -0.20000 * 255.0, //
          -0.01490, -0.05000, 1.19490, 0.0, -0.20000 * 255.0, //
          0.0, 0.0, 0.0, 1.0, 0.0, //
        ];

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
          expect(thumb.restingBlendMode, isNull);
          expect(thumb.restingBackdropBlurSigma, 2.0);
          expect(
            thumb.restingBackdropMatrix,
            brightness == Brightness.dark
                ? expectedDarkMatrix
                : expectedLightMatrix,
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

    testWidgets(
      'minimizes on scroll down, expands on scroll up or tap, and honors onScrollUp/override',
      (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassScrollChromeScope(
              child: Stack(
                children: [
                  ListView.builder(
                    controller: scroll,
                    itemCount: 40,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 60, child: Text('Item $i')),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: GlassTabBar(
                      items: _items,
                      selectedIndex: 0,
                      onSelected: (_) {},
                      minimizeBehavior:
                          GlassTabBarMinimizeBehavior.onScrollDown,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home'), findsOneWidget);
        scroll.jumpTo(120);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);
        expect(find.text('Library'), findsNothing);

        // Tap minimized pill to restore full bar.
        await tester.tap(find.bySemanticsLabel('Expand tabs (Home)'));
        await tester.pumpAndSettle();
        expect(find.text('Library'), findsOneWidget);

        // Scroll back up then down again to confirm automatic minimize resumes.
        scroll.jumpTo(80);
        await tester.pumpAndSettle();
        expect(find.text('Library'), findsOneWidget);
        scroll.jumpTo(160);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);

        // Explicit minimized override and onScrollUp behavior (check circular 56x56).
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 1,
                  onSelected: (_) {},
                  minimized: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Library)'), findsOneWidget);
        final minNoSearchRect = tester.getRect(
          find.ancestor(
            of: find.bySemanticsLabel('Expand tabs (Library)'),
            matching: find.byType(GlassContainer),
          ),
        );
        expect(minNoSearchRect.width, closeTo(56.0, 0.5));
        expect(minNoSearchRect.height, closeTo(56.0, 0.5));

        // Explicit minimized override WITH search keeps leading pill circular 56x56.
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 1,
                  onSelected: (_) {},
                  minimized: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final minWithSearchRect = tester.getRect(
          find.ancestor(
            of: find.bySemanticsLabel('Expand tabs (Library)'),
            matching: find.byType(GlassContainer),
          ),
        );
        expect(minWithSearchRect.width, closeTo(56.0, 0.5));
        expect(minWithSearchRect.height, closeTo(56.0, 0.5));

        final upScroll = ScrollController();
        addTearDown(upScroll.dispose);
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassScrollChromeScope(
              child: Stack(
                children: [
                  ListView.builder(
                    controller: upScroll,
                    itemCount: 40,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 60, child: Text('Up $i')),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: GlassTabBar(
                      items: _items,
                      selectedIndex: 0,
                      onSelected: (_) {},
                      minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollUp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        upScroll.jumpTo(160);
        await tester.pumpAndSettle();
        expect(find.text('Library'), findsOneWidget);
        upScroll.jumpTo(110);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);
      },
    );

    testWidgets(
      'morphs detached search pill via LiquidGlassBlendGroup, accepts input, and closes via cancel/Escape/pill',
      (tester) async {
        final activeEvents = <bool>[];
        final queries = <String>[];

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  search: GlassTabBarSearch(
                    placeholder: 'Find manga',
                    onActiveChanged: activeEvents.add,
                    onChanged: queries.add,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(LiquidGlassBlendGroup), findsOneWidget);
        expect(find.byType(GlassSearchBar), findsNothing);

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        expect(activeEvents, [true]);
        expect(find.byType(GlassSearchBar), findsOneWidget);
        expect(find.bySemanticsLabel('Close search'), findsNWidgets(2));
        // No GlassContainer should be nested inside another GlassContainer.
        for (final container in find.byType(GlassContainer).evaluate()) {
          expect(
            find.descendant(
              of: find.byWidget(container.widget),
              matching: find.byType(GlassContainer),
              skipOffstage: false,
            ),
            findsNothing,
          );
        }

        await tester.enterText(find.byType(CupertinoTextField), 'Akira');
        await tester.pump();
        expect(queries.last, 'Akira');

        // Close via Cancel icon button.
        await tester.tap(find.bySemanticsLabel('Close search').last);
        await tester.pumpAndSettle();
        expect(activeEvents, [true, false]);
        expect(find.byType(GlassSearchBar), findsNothing);

        // Reopen and close via Escape key.
        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(activeEvents, [true, false, true, false]);

        // Reopen and close via leading return pill.
        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Close search').first);
        await tester.pumpAndSettle();
        expect(activeEvents, [true, false, true, false, true, false]);

        // Reduce Transparency omits LiquidGlass / LiquidGlassBlendGroup completely.
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
            theme: const GlassThemeData(
              reduceTransparency: true,
              reduceMotion: true,
            ),
          ),
        );
        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassBlendGroup), findsNothing);
        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pump();
        expect(find.byType(GlassSearchBar), findsOneWidget);
        expect(find.byType(LiquidGlass), findsNothing);
      },
    );

    testWidgets(
      'mounts bottomAccessory inside shared BackdropGroup, preserves state, and avoids 320pt overflow',
      (tester) async {
        final accessoryKey = GlobalKey();
        Future<void> pump({required bool minimized}) {
          return tester.pumpWidget(
            wrapCupertinoApp(
              Center(
                child: SizedBox(
                  width: 320,
                  child: GlassTabBar(
                    items: _items,
                    selectedIndex: 0,
                    onSelected: (_) {},
                    minimized: minimized,
                    search: const GlassTabBarSearch(),
                    bottomAccessory: _AccessoryStateProbe(key: accessoryKey),
                  ),
                ),
              ),
            ),
          );
        }

        await pump(minimized: false);
        await tester.pumpAndSettle();
        expect(find.byType(BackdropGroup), findsOneWidget);
        final initialState = tester.state(find.byKey(accessoryKey));
        expect(tester.takeException(), isNull);

        await pump(minimized: true);
        await tester.pumpAndSettle();
        expect(tester.state(find.byKey(accessoryKey)), same(initialState));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('mirrors minimized pill and search morph cleanly in RTL', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapCupertinoApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
          ),
          theme: const GlassThemeData(reduceMotion: true),
        ),
      );
      await tester.pump();
      final pillX = tester
          .getCenter(find.bySemanticsLabel('Expand tabs (Home)'))
          .dx;
      final searchX = tester.getCenter(find.bySemanticsLabel('Search')).dx;
      expect(pillX, greaterThan(searchX));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'handles trailingAction wider than 56pt in minimize mode without overflow',
      (tester) async {
        for (final trailing in [
          GlassIconButton(
            size: 62,
            icon: const Icon(CupertinoIcons.add),
            semanticLabel: 'Add',
            onPressed: () {},
          ),
          GlassButton(label: 'New', width: 96, onTap: () {}),
        ]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              Center(
                child: SizedBox(
                  width: 360,
                  child: GlassTabBar(
                    items: _items,
                    selectedIndex: 0,
                    onSelected: (_) {},
                    minimized: false,
                    trailingAction: trailing,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final capsuleRight = tester
              .getRect(find.byType(GlassContainer).first)
              .right;
          final trailingLeft = tester.getRect(find.byWidget(trailing)).left;
          expect(trailingLeft - capsuleRight, closeTo(12.0, 0.5));
        }
      },
    );

    testWidgets(
      're-minimizes when search clears or controlled search closes after tapping minimized pill',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        expect(find.byType(GlassSearchBar), findsOneWidget);

        // Clearing search while minimized: true must re-minimize the bar.
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);

        // Controlled search open -> close clears _temporarilyExpanded under scroll chrome.
        final scrollController = GlassScrollChromeController(
          const GlassScrollChromeState(scrollOffset: 120, isMinimized: true),
        );
        addTearDown(scrollController.dispose);
        Widget controlled(bool active) => wrapCupertinoApp(
          GlassScrollChromeScope(
            controller: scrollController,
            child: Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
                  isSearchActive: active,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(controlled(false));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Expand tabs (Home)'));
        await tester.pumpAndSettle();
        expect(find.text('Library'), findsOneWidget);

        await tester.pumpWidget(controlled(true));
        await tester.pumpAndSettle();
        await tester.pumpWidget(controlled(false));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);
      },
    );

    testWidgets(
      'resets active drag on mid-drag minimize so subsequent selectedIndex updates animate',
      (tester) async {
        var selected = 0;
        var minimized = false;
        late StateSetter update;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Center(
                  child: SizedBox(
                    width: 360,
                    child: GlassTabBar(
                      items: _items,
                      selectedIndex: selected,
                      onSelected: (i) => setState(() => selected = i),
                      minimized: minimized,
                    ),
                  ),
                );
              },
            ),
          ),
        );

        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassTabBar)),
        );
        await gesture.moveBy(const Offset(24, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(80, 0));
        await tester.pump();

        update(() => minimized = true);
        await tester.pumpAndSettle();
        await gesture.up();
        await tester.pumpAndSettle();

        update(() {
          minimized = false;
          selected = 2;
        });
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          greaterThan(initialLeft + 150),
        );
      },
    );

    testWidgets(
      'keeps blend group active at mid-morph 320pt, preserves accessory state across search, snaps on reduceMotion, and omits layers in reduceTransparency',
      (tester) async {
        final accessoryKey = GlobalKey();
        var reduceMotion = false;
        var active = false;
        late StateSetter update;

        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return GlassTheme(
                  data: GlassThemeData(reduceMotion: reduceMotion),
                  child: Center(
                    child: SizedBox(
                      width: 320,
                      child: GlassTabBar(
                        items: _items,
                        selectedIndex: 0,
                        onSelected: (_) {},
                        isSearchActive: active,
                        search: const GlassTabBarSearch(),
                        bottomAccessory: _AccessoryStateProbe(
                          key: accessoryKey,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );

        final initialState = tester.state(find.byKey(accessoryKey));
        update(() => active = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));
        expect(tester.takeException(), isNull);
        final blendGroup = tester.widget<LiquidGlassBlendGroup>(
          find.byType(LiquidGlassBlendGroup),
        );
        expect(blendGroup.blend, greaterThan(0.0));

        // Toggling reduceMotion on mid-search snaps _searchController cleanly.
        update(() => reduceMotion = true);
        await tester.pump();
        expect(find.byType(GlassSearchBar), findsOneWidget);
        expect(tester.state(find.byKey(accessoryKey)), same(initialState));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 320,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  isSearchActive: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
            theme: const GlassThemeData(
              reduceTransparency: true,
              reduceMotion: true,
            ),
          ),
        );
        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassLayer), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'ignores move/up before collapse midpoint when minimized mid-drag and syncs search null -> non-null when isSearchActive is true',
      (tester) async {
        final calls = <int>[];
        final feedback = RecordingGlassFeedback();
        var minimized = false;
        late StateSetter update;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Center(
                  child: SizedBox(
                    width: 360,
                    child: GlassTabBar(
                      items: _items,
                      selectedIndex: 0,
                      onSelected: calls.add,
                      minimized: minimized,
                    ),
                  ),
                );
              },
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassTabBar)),
        );
        await gesture.moveBy(const Offset(24, 0));
        await tester.pump();
        update(() => minimized = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        feedback.clear();
        // Move past midpoint and lift while capsule is still mounted (0 < minT < 0.5).
        await gesture.moveBy(const Offset(140, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        expect(feedback.events, isEmpty);

        // search: null -> GlassTabBarSearch() while isSearchActive: true must sync both controllers.
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                  isSearchActive: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(GlassSearchBar), findsNothing);

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                  isSearchActive: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(GlassSearchBar), findsOneWidget);
        expect(find.bySemanticsLabel('Close search'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'supports unbounded horizontal width when minimized with search under reduceTransparency true/false',
      (tester) async {
        for (final reduceTransparency in [false, true]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: true,
                  search: const GlassTabBarSearch(),
                ),
              ),
              theme: GlassThemeData(
                reduceTransparency: reduceTransparency,
                reduceMotion: true,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.bySemanticsLabel('Expand tabs (Home)'), findsOneWidget);
          expect(find.bySemanticsLabel('Search'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'does not commit cancelled drag on fast flick if second pointer touches down before lift',
      (tester) async {
        final calls = <int>[];
        final feedback = RecordingGlassFeedback();
        var minimized = false;
        late StateSetter update;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Center(
                  child: SizedBox(
                    width: 360,
                    child: GlassTabBar(
                      items: _items,
                      selectedIndex: 0,
                      onSelected: calls.add,
                      minimized: minimized,
                    ),
                  ),
                );
              },
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        final center = tester.getCenter(find.byType(GlassTabBar));
        final p1 = await tester.startGesture(center);
        await p1.moveBy(const Offset(24, 0));
        await tester.pump();
        update(() => minimized = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        feedback.clear();

        // Second touch clears _dragCancelled via onPointerDown while _isDragging stays false.
        final p2 = await tester.startGesture(center + const Offset(10, 0));
        await tester.pump();
        // Fast flick lift on p1 must still be ignored by _handlePanEnd.
        await p1.moveBy(
          const Offset(80, 0),
          timeStamp: const Duration(milliseconds: 20),
        );
        await p1.up();
        await tester.pump();
        await p2.up();
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        expect(feedback.events, isEmpty);
      },
    );

    testWidgets(
      'ignores tap lift after minimize or search starts while capsule is still shrinking',
      (tester) async {
        for (final mode in ['minimize', 'search']) {
          final calls = <int>[];
          final feedback = RecordingGlassFeedback();
          var minimized = false;
          var searchActive = false;
          late StateSetter update;
          await tester.pumpWidget(
            wrapCupertinoApp(
              StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return Center(
                    child: SizedBox(
                      width: 360,
                      child: GlassTabBar(
                        items: _items,
                        selectedIndex: 0,
                        onSelected: calls.add,
                        minimized: mode == 'minimize' ? minimized : null,
                        isSearchActive: mode == 'search' ? searchActive : null,
                        search: mode == 'search'
                            ? const GlassTabBarSearch()
                            : null,
                      ),
                    ),
                  );
                },
              ),
              theme: GlassThemeData(feedback: feedback),
            ),
          );

          final rect = tester.getRect(find.byType(GlassTabBar));
          final tab2 = Offset(
            rect.right - (mode == 'search' ? 100 : 30),
            rect.center.dy,
          );
          final down = await tester.startGesture(tab2);
          // Trigger minimize/search before releasing (both < kPressTimeout and after onTapDown).
          await tester.pump(const Duration(milliseconds: 120));
          update(() {
            if (mode == 'minimize') {
              minimized = true;
            } else {
              searchActive = true;
            }
          });
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          feedback.clear();
          await down.up();
          await tester.pumpAndSettle();
          expect(calls, isEmpty);
          expect(feedback.events, isEmpty);
        }
      },
    );

    testWidgets(
      'respects GlassTabBarSearch.autofocus when search is expanded',
      (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  key: const ValueKey('autofocus-false'),
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  isSearchActive: true,
                  search: GlassTabBarSearch(
                    focusNode: focusNode,
                    autofocus: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final searchBar = tester.widget<GlassSearchBar>(
          find.byType(GlassSearchBar),
        );
        expect(searchBar.autofocus, isFalse);
        expect(focusNode.hasFocus, isFalse);

        final defaultFocusNode = FocusNode();
        addTearDown(defaultFocusNode.dispose);
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  key: const ValueKey('autofocus-true'),
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  isSearchActive: true,
                  search: GlassTabBarSearch(focusNode: defaultFocusNode),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final defaultSearchBar = tester.widget<GlassSearchBar>(
          find.byType(GlassSearchBar),
        );
        expect(defaultSearchBar.autofocus, isTrue);
        expect(defaultFocusNode.hasFocus, isTrue);
      },
    );

    testWidgets(
      'preserves GlassSearchBar state and input text across searchT == 0.99 transition boundary',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  search: const GlassTabBarSearch(placeholder: 'Find'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.bySemanticsLabel('Search'));
        // Mid-open: searchT > 0.01 and < 0.99 (wrapped in ClipRect/OverflowBox).
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final searchBarFinder = find.byType(GlassSearchBar);
        expect(searchBarFinder, findsOneWidget);
        final openState = tester.state(searchBarFinder);
        await tester.enterText(find.byType(CupertinoTextField), 'Gantz');
        await tester.pump();

        // Settle past searchT == 0.99 (ClipRect/OverflowBox removed).
        await tester.pumpAndSettle();
        expect(tester.state(searchBarFinder), same(openState));
        expect(
          tester
              .widget<CupertinoTextField>(find.byType(CupertinoTextField))
              .controller!
              .text,
          'Gantz',
        );

        // Close via leading return pill (does not call _handleCancel) and
        // confirm state and text survive dropping back below searchT == 0.99.
        await tester.tap(find.bySemanticsLabel('Close search').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.state(searchBarFinder), same(openState));
        expect(
          tester
              .widget<CupertinoTextField>(find.byType(CupertinoTextField))
              .controller!
              .text,
          'Gantz',
        );
        await tester.pumpAndSettle();
        expect(find.byType(GlassSearchBar), findsNothing);
      },
    );

    testWidgets(
      'forwards tintColor to expanded GlassSearchBar and cancel pill',
      (tester) async {
        const customTint = Color(0xFF5856D6);
        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  tintColor: customTint,
                  isSearchActive: true,
                  search: const GlassTabBarSearch(autofocus: false),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final searchBar = tester.widget<GlassSearchBar>(
          find.byType(GlassSearchBar),
        );
        expect(searchBar.tintColor, customTint);
        final searchContainers = tester.widgetList<GlassContainer>(
          find.descendant(
            of: find.byType(GlassSearchBar),
            matching: find.byType(GlassContainer),
          ),
        );
        expect(searchContainers, hasLength(2));
        for (final container in searchContainers) {
          expect(container.tintColor, customTint);
        }
      },
    );

    testWidgets(
      'keeps full capsule height while minT <= 0.5 during scroll minimize without search',
      (tester) async {
        var minimized = false;
        late StateSetter update;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return Center(
                  child: SizedBox(
                    width: 360,
                    child: GlassTabBar(
                      height: 72,
                      padding: EdgeInsets.zero,
                      items: _items,
                      selectedIndex: 0,
                      onSelected: (_) {},
                      minimized: minimized,
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        update(() => minimized = true);
        // Sample mid-transition while showCompactLeading is still false (0 < minT <= 0.5).
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.bySemanticsLabel('Expand tabs (Home)'), findsNothing);
        final midCapsuleRect = tester.getRect(
          find.byType(GlassContainer).first,
        );
        expect(midCapsuleRect.height, closeTo(72.0, 0.1));
        expect(midCapsuleRect.width, lessThan(360.0));

        // Once settled at minT == 1.0, the minimized pill is a 56x56 circle.
        await tester.pumpAndSettle();
        final minPillRect = tester.getRect(
          find.ancestor(
            of: find.bySemanticsLabel('Expand tabs (Home)'),
            matching: find.byType(GlassContainer),
          ),
        );
        expect(minPillRect.width, closeTo(56.0, 0.5));
        expect(minPillRect.height, closeTo(56.0, 0.5));
      },
    );

    testWidgets(
      'renders flat shadow-free native accents and primary search return pill',
      (tester) async {
        IconThemeData iconThemeFor(IconData icon) => tester
            .widget<IconTheme>(
              find
                  .ancestor(
                    of: find.byIcon(icon),
                    matching: find.byType(IconTheme),
                  )
                  .first,
            )
            .data;

        Future<void> pumpTabBar({
          required Brightness brightness,
          bool reduceTransparency = false,
          bool minimized = false,
          bool isSearchActive = false,
        }) => tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  minimized: minimized,
                  isSearchActive: isSearchActive ? true : null,
                  search: isSearchActive
                      ? const GlassTabBarSearch(autofocus: false)
                      : null,
                ),
              ),
            ),
            rootBrightness: brightness,
            theme: GlassThemeData(
              brightness: brightness,
              reduceTransparency: reduceTransparency,
            ),
          ),
        );

        await pumpTabBar(brightness: Brightness.dark);
        await tester.pumpAndSettle();
        final darkIcon = iconThemeFor(CupertinoIcons.house_fill);
        final darkLabel = tester.widget<Text>(find.text('Home')).style!;
        expect(darkIcon.shadows, isNull);
        expect(darkLabel.shadows, isNull);
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.house_fill),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.text('Home'),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );
        expect(
          tester.layers.whereType<BackdropFilterLayer>().where(
            (layer) =>
                layer.runtimeType == BackdropFilterLayer &&
                layer.backdropKey == null &&
                layer.filter is ColorFilter,
          ),
          hasLength(6),
        );
        expect(
          tester.layers.whereType<BackdropFilterLayer>().where(
            (layer) =>
                layer.runtimeType == BackdropFilterLayer &&
                layer.backdropKey == null,
          ),
          hasLength(7),
        );
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.book),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.text('Library'),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );
        final darkUnselectedLabel = tester.widget<Text>(find.text('Library'));
        expect(darkUnselectedLabel.style?.color, GlassColors.dark.labelPrimary);
        expect(darkUnselectedLabel.style?.shadows, isNull);
        final darkUnselectedTint = tester.widget<GlassVibrantTint>(
          find.ancestor(
            of: find.text('Library'),
            matching: find.byType(GlassVibrantTint),
          ),
        );
        expect(darkUnselectedTint.color, CupertinoColors.white);

        await pumpTabBar(brightness: Brightness.dark, minimized: true);
        await tester.pumpAndSettle();
        final darkMinIcon = iconThemeFor(CupertinoIcons.house_fill);
        expect(darkMinIcon.shadows, isNull);
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.house_fill),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );

        await pumpTabBar(brightness: Brightness.dark, isSearchActive: true);
        await tester.pumpAndSettle();
        final darkSearchReturnIcon = iconThemeFor(CupertinoIcons.house_fill);
        expect(darkSearchReturnIcon.color, GlassColors.dark.labelPrimary);
        expect(darkSearchReturnIcon.shadows, isNull);
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.house_fill),
            matching: find.byType(GlassVibrantTint),
          ),
          findsNothing,
        );

        await pumpTabBar(brightness: Brightness.light, isSearchActive: true);
        await tester.pumpAndSettle();
        final lightSearchReturnIcon = iconThemeFor(CupertinoIcons.house_fill);
        expect(lightSearchReturnIcon.color, GlassColors.light.labelPrimary);
        expect(lightSearchReturnIcon.shadows, isNull);

        await pumpTabBar(brightness: Brightness.light, minimized: true);
        await tester.pumpAndSettle();
        final lightMinIcon = iconThemeFor(CupertinoIcons.house_fill);
        expect(lightMinIcon.shadows, isNull);

        await pumpTabBar(
          brightness: Brightness.dark,
          reduceTransparency: true,
          minimized: true,
        );
        await tester.pumpAndSettle();
        final opaqueDarkMinIcon = iconThemeFor(CupertinoIcons.house_fill);
        expect(opaqueDarkMinIcon.color, GlassColors.dark.accent);
        expect(opaqueDarkMinIcon.shadows, isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);

        await pumpTabBar(brightness: Brightness.light);
        await tester.pumpAndSettle();
        final lightIcon = iconThemeFor(CupertinoIcons.house_fill);
        final lightLabel = tester.widget<Text>(find.text('Home')).style!;
        expect(lightIcon.shadows, isNull);
        expect(lightLabel.shadows, isNull);
        final lightUnselectedTint = tester.widget<GlassVibrantTint>(
          find.ancestor(
            of: find.text('Library'),
            matching: find.byType(GlassVibrantTint),
          ),
        );
        expect(lightUnselectedTint.color, CupertinoColors.black);

        await pumpTabBar(brightness: Brightness.dark, reduceTransparency: true);
        await tester.pumpAndSettle();
        final opaqueDarkIcon = iconThemeFor(CupertinoIcons.house_fill);
        final opaqueDarkLabel = tester.widget<Text>(find.text('Home')).style!;
        final opaqueThumb = tester.widget<GlassLensThumb>(
          find.byType(GlassLensThumb),
        );
        expect(opaqueDarkIcon.color, GlassColors.dark.accent);
        expect(opaqueDarkIcon.shadows, isNull);
        expect(opaqueDarkLabel.color, GlassColors.dark.accent);
        expect(opaqueDarkLabel.shadows, isNull);
        expect(opaqueThumb.restingBlendMode, isNull);
        expect(opaqueThumb.restingBackdropMatrix, isNull);
        expect(opaqueThumb.restingBackdropBlurSigma, 0.0);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  surfaceStyle: GlassSurfaceStyle.solid,
                  onSelected: (_) {},
                ),
              ),
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        await tester.pumpAndSettle();
        final solidThumb = tester.widget<GlassLensThumb>(
          find.byType(GlassLensThumb),
        );
        expect(solidThumb.restingBlendMode, isNull);
        expect(solidThumb.restingBackdropMatrix, isNull);
        expect(solidThumb.restingBackdropBlurSigma, 0.0);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  selectedColor: const Color(0x44FF0000),
                  onSelected: (_) {},
                ),
              ),
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        final customThumb = tester.widget<GlassLensThumb>(
          find.byType(GlassLensThumb),
        );
        expect(customThumb.restingBlendMode, isNull);
        expect(customThumb.restingBackdropMatrix, isNull);
        expect(customThumb.restingBackdropBlurSigma, 0.0);
      },
    );
  });
}

class _AccessoryStateProbe extends StatefulWidget {
  const _AccessoryStateProbe({super.key});

  @override
  State<_AccessoryStateProbe> createState() => _AccessoryStateProbeState();
}

class _AccessoryStateProbeState extends State<_AccessoryStateProbe> {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 44, child: Center(child: Text('Now Playing')));
}
