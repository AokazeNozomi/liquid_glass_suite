import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassScrollChromeScope', () {
    testWidgets(
      'tracks primary vertical scroll offsets, minimization, and reset',
      (tester) async {
        final chrome = GlassScrollChromeController();
        final scroll = ScrollController();
        addTearDown(chrome.dispose);
        addTearDown(scroll.dispose);

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: chrome,
              child: ListView.builder(
                controller: scroll,
                itemCount: 40,
                itemBuilder: (_, i) => SizedBox(height: 60, child: Text('R$i')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(chrome.value.scrollOffset, 0.0);
        expect(chrome.value.bottomDistance, greaterThan(0.0));
        expect(chrome.value.isMinimized, isFalse);

        scroll.jumpTo(120);
        await tester.pump();
        expect(chrome.value.scrollOffset, closeTo(120.0, 0.5));
        expect(chrome.value.isScrollingDown, isTrue);
        expect(chrome.value.isMinimized, isTrue);

        scroll.jumpTo(80);
        await tester.pump();
        expect(chrome.value.isScrollingDown, isFalse);
        expect(chrome.value.isMinimized, isFalse);

        scroll.jumpTo(140);
        await tester.pump();
        expect(chrome.value.isMinimized, isTrue);

        scroll.jumpTo(4);
        await tester.pump();
        expect(chrome.value.isMinimized, isFalse);

        chrome.reset();
        expect(chrome.value, const GlassScrollChromeState());
      },
    );

    testWidgets(
      'ignores horizontal depth-0 and nested vertical depth-1 scrollables',
      (tester) async {
        final horizChrome = GlassScrollChromeController();
        final horizScroll = ScrollController();
        addTearDown(horizChrome.dispose);
        addTearDown(horizScroll.dispose);

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: horizChrome,
              child: GlassScrollEdgeEffect(
                fadeTop: true,
                fadeBottom: true,
                child: ListView.builder(
                  controller: horizScroll,
                  scrollDirection: Axis.horizontal,
                  itemCount: 30,
                  itemBuilder: (_, i) =>
                      SizedBox(width: 100, child: Text('H$i')),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        horizScroll.jumpTo(200);
        await tester.pumpAndSettle();
        expect(horizChrome.value.scrollOffset, 0.0);
        expect(horizChrome.value.isMinimized, isFalse);
        expect(find.byType(BackdropFilter), findsNothing);

        final outerChrome = GlassScrollChromeController();
        final innerScroll = ScrollController();
        addTearDown(outerChrome.dispose);
        addTearDown(innerScroll.dispose);

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: outerChrome,
              child: ListView(
                children: [
                  SizedBox(
                    height: 300,
                    child: ListView.builder(
                      controller: innerScroll,
                      itemCount: 40,
                      itemBuilder: (_, i) =>
                          SizedBox(height: 50, child: Text('Inner $i')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        innerScroll.jumpTo(250);
        await tester.pumpAndSettle();
        expect(outerChrome.value.scrollOffset, 0.0);
        expect(outerChrome.value.isMinimized, isFalse);
      },
    );

    testWidgets(
      'ignores top and bottom outOfRange overscroll bounces when updating direction/minimized',
      (tester) async {
        final chrome = GlassScrollChromeController();
        final scroll = ScrollController();
        addTearDown(chrome.dispose);
        addTearDown(scroll.dispose);

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: chrome,
              child: ListView.builder(
                controller: scroll,
                physics: const BouncingScrollPhysics(),
                itemCount: 30,
                itemBuilder: (_, i) => SizedBox(height: 50, child: Text('B$i')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Top overscroll bounce.
        scroll.jumpTo(-80);
        await tester.pump();
        scroll.jumpTo(0);
        await tester.pump();
        expect(chrome.value.isScrollingDown, isFalse);
        expect(chrome.value.isMinimized, isFalse);

        // Scroll to bottom and verify minimized.
        final max = scroll.position.maxScrollExtent;
        scroll.jumpTo(max);
        await tester.pump();
        expect(chrome.value.isMinimized, isTrue);
        expect(chrome.value.isScrollingDown, isTrue);

        // Bottom overscroll bounce back to max must not flip direction/minimized.
        scroll.jumpTo(max + 90);
        await tester.pump();
        scroll.jumpTo(max);
        await tester.pump();
        expect(chrome.value.isScrollingDown, isTrue);
        expect(chrome.value.isMinimized, isTrue);
      },
    );

    testWidgets(
      'does not rebuild scrollable subtree while GlassScrollEdgeEffect updates on scroll',
      (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        var buildCount = 0;

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              child: GlassScrollEdgeEffect(
                fadeTop: true,
                fadeBottom: false,
                child: _BuildCounterProbe(
                  onBuild: () => buildCount++,
                  child: ListView.builder(
                    controller: scroll,
                    itemCount: 40,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 60, child: Text('P$i')),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(buildCount, 1);

        scroll.jumpTo(120);
        await tester.pumpAndSettle();
        scroll.jumpTo(40);
        await tester.pumpAndSettle();
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(buildCount, 1);
      },
    );

    test('GlassScrollChromeState copyWith, equality, and hashCode', () {
      const base = GlassScrollChromeState();
      final moved = base.copyWith(
        scrollOffset: 32,
        bottomDistance: 120,
        isScrollingDown: true,
        isMinimized: true,
      );
      expect(
        moved,
        const GlassScrollChromeState(
          scrollOffset: 32,
          bottomDistance: 120,
          isScrollingDown: true,
          isMinimized: true,
        ),
      );
      expect(moved.hashCode, equals(moved.copyWith().hashCode));
      expect(moved, isNot(equals(base)));
    });

    testWidgets(
      'migrates cleanly when controller swaps and ignores stale persistentCallbacks update after reset()',
      (tester) async {
        final ctrlA = GlassScrollChromeController();
        final ctrlB = GlassScrollChromeController();
        final scroll = ScrollController();
        addTearDown(ctrlA.dispose);
        addTearDown(ctrlB.dispose);
        addTearDown(scroll.dispose);

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: ctrlA,
              child: ListView.builder(
                controller: scroll,
                itemCount: 40,
                itemBuilder: (_, i) => SizedBox(height: 60, child: Text('S$i')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        scroll.jumpTo(90);
        await tester.pump();
        expect(ctrlA.value.scrollOffset, closeTo(90.0, 0.5));

        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: ctrlB,
              child: ListView.builder(
                controller: scroll,
                itemCount: 40,
                itemBuilder: (_, i) => SizedBox(height: 60, child: Text('S$i')),
              ),
            ),
          ),
        );
        await tester.pump();
        final prevA = ctrlA.value.scrollOffset;
        scroll.jumpTo(150);
        await tester.pump();
        expect(ctrlB.value.scrollOffset, closeTo(150.0, 0.5));
        expect(ctrlA.value.scrollOffset, closeTo(prevA, 0.5));

        // Dispatch a ScrollMetricsNotification during build (persistentCallbacks),
        // then call reset() before the post-frame callback drains.
        final ctrlC = GlassScrollChromeController();
        addTearDown(ctrlC.dispose);
        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: ctrlC,
              child: Builder(
                builder: (ctx) {
                  ScrollMetricsNotification(
                    metrics: FixedScrollMetrics(
                      minScrollExtent: 0,
                      maxScrollExtent: 400,
                      pixels: 120,
                      viewportDimension: 300,
                      axisDirection: AxisDirection.down,
                      devicePixelRatio: 1.0,
                    ),
                    context: ctx,
                  ).dispatch(ctx);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        ctrlC.reset();
        await tester.pump();
        expect(ctrlC.value, const GlassScrollChromeState());

        // Second notification after reset() in same persistentCallbacks frame
        // must compute from resting state rather than invalidated _pendingState.
        final ctrlD = GlassScrollChromeController();
        addTearDown(ctrlD.dispose);
        await tester.pumpWidget(
          harness(
            child: GlassScrollChromeScope(
              controller: ctrlD,
              child: Builder(
                builder: (ctx) {
                  ScrollUpdateNotification(
                    metrics: FixedScrollMetrics(
                      minScrollExtent: 0,
                      maxScrollExtent: 400,
                      pixels: 120,
                      viewportDimension: 300,
                      axisDirection: AxisDirection.down,
                      devicePixelRatio: 1.0,
                    ),
                    context: ctx,
                    scrollDelta: 120,
                  ).dispatch(ctx);
                  ctrlD.reset();
                  ScrollMetricsNotification(
                    metrics: FixedScrollMetrics(
                      minScrollExtent: 0,
                      maxScrollExtent: 400,
                      pixels: 125,
                      viewportDimension: 300,
                      axisDirection: AxisDirection.down,
                      devicePixelRatio: 1.0,
                    ),
                    context: ctx,
                  ).dispatch(ctx);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        await tester.pump();
        expect(ctrlD.value.isMinimized, isFalse);
        expect(ctrlD.value.isScrollingDown, isFalse);
        expect(ctrlD.value.scrollOffset, closeTo(125.0, 0.5));
      },
    );
  });
}

class _BuildCounterProbe extends StatelessWidget {
  const _BuildCounterProbe({required this.onBuild, required this.child});

  final VoidCallback onBuild;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return child;
  }
}
