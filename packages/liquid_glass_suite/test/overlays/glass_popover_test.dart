import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassPopover', () {
    testWidgets('opens custom content and closes programmatically', (
      tester,
    ) async {
      late VoidCallback closeFn;
      await tester.pumpWidget(
        wrapApp(
          GlassPopover(
            popoverWidth: 240,
            popoverHeight: 160,
            triggerBuilder: (_, toggle) =>
                GlassButton(label: 'Popover', onTap: toggle),
            contentBuilder: (ctx, close) {
              closeFn = close;
              final style = InheritedGlassSurfaceStyle.of(ctx);
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Style: ${style.name}'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Popover'));
      await tester.pumpAndSettle();
      expect(find.text('Style: solid'), findsOneWidget);

      closeFn();
      await tester.pumpAndSettle();
      expect(find.text('Style: solid'), findsNothing);
    });

    testWidgets(
      'shrinks to fit short content when popoverHeight is null and dismisses on outside tap',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: GlassPopover(
                  inPlaceMorph: false,
                  popoverWidth: 260,
                  alignment: GlassMenuAlignment.topCenter,
                  semanticLabel: 'Short Popover',
                  triggerBuilder: (_, toggle) =>
                      GlassButton(label: 'Open Short', onTap: toggle),
                  contentBuilder: (_, _) => const SizedBox(
                    height: 120,
                    child: Center(child: Text('Compact Content')),
                  ),
                ),
              ),
            ),
          ),
        );

        final triggerRect = tester.getRect(find.text('Open Short'));
        await tester.tap(find.text('Open Short'));
        await tester.pumpAndSettle();

        expect(find.text('Compact Content'), findsOneWidget);
        final platterRect = tester.getRect(
          find.bySemanticsLabel('Short Popover'),
        );
        expect(platterRect.height, lessThan(180));
        expect(platterRect.height, greaterThanOrEqualTo(118));
        expect(platterRect.bottom, lessThan(triggerRect.top + 8));

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Compact Content'), findsNothing);
      },
    );

    testWidgets('parent setState inside onOpen does not throw markNeedsBuild', (
      tester,
    ) async {
      var openCount = 0;
      await tester.pumpWidget(
        wrapApp(
          StatefulBuilder(
            builder: (context, setState) => GlassPopover(
              onOpen: () => setState(() => openCount++),
              onClose: () => setState(() {}),
              triggerBuilder: (_, toggle) =>
                  GlassButton(label: 'Toggle Host', onTap: toggle),
              contentBuilder: (_, close) => Padding(
                padding: const EdgeInsets.all(16),
                child: GlassButton(label: 'Dismiss Host', onTap: close),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Toggle Host'));
      await tester.pumpAndSettle();
      expect(openCount, 1);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.text('Dismiss Host'), findsOneWidget);

      await tester.tap(find.text('Dismiss Host'));
      await tester.pumpAndSettle();
      expect(find.text('Dismiss Host'), findsNothing);
    });

    testWidgets('inPlaceMorph unmounts inline GlassIconButton while open', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapApp(
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 24, right: 24),
              child: GlassPopover(
                popoverWidth: 240,
                popoverHeight: 160,
                alignment: GlassMenuAlignment.bottomRight,
                semanticLabel: 'Standalone Morph Popover',
                triggerBuilder: (_, toggle) => GlassIconButton(
                  size: 44,
                  semanticLabel: 'Popover Trigger',
                  icon: const Icon(CupertinoIcons.slider_horizontal_3),
                  onPressed: toggle,
                ),
                contentBuilder: (_, close) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: GlassButton(label: 'Close Popover', onTap: close),
                ),
              ),
            ),
          ),
          highContrast: false,
        ),
      );

      expect(find.byType(GlassIconButton), findsOneWidget);
      final triggerRect = tester.getRect(find.byType(GlassIconButton));
      expect(triggerRect.size, const Size(44, 44));

      await tester.tap(find.byType(GlassIconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));

      expect(find.byType(GlassIconButton), findsNothing);

      final morphingRect = tester.getRect(find.byType(LiquidGlass).first);
      expect(morphingRect.width, greaterThan(triggerRect.width));
      expect(morphingRect.width, lessThan(240.0));
      expect(morphingRect.right, closeTo(triggerRect.right, 1.5));

      await tester.pumpAndSettle();
      expect(find.byType(GlassIconButton), findsNothing);
      final settledRect = tester.getRect(find.byType(LiquidGlass).first);
      expect(settledRect.width, closeTo(240.0, 1.0));
      expect(settledRect.right, closeTo(triggerRect.right, 1.5));

      await tester.tap(find.text('Close Popover'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassIconButton), findsOneWidget);
    });

    testWidgets(
      'inPlaceMorph with morphSourceKey expands from enclosing pill and reports overlay activity',
      (tester) async {
        final pillKey = GlobalKey();
        final activeEvents = <bool>[];
        var overlayActive = false;

        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) {
                final row = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(CupertinoIcons.captions_bubble),
                    ),
                    const SizedBox(width: 8),
                    GlassPopover(
                      inPlaceMorph: true,
                      morphSourceKey: pillKey,
                      popoverWidth: 236,
                      popoverHeight: 160,
                      alignment: GlassMenuAlignment.bottomRight,
                      semanticLabel: 'Pill Morph Popover',
                      onOverlayActiveChanged: (active) {
                        activeEvents.add(active);
                        setState(() => overlayActive = active);
                      },
                      morphPlaceholderBuilder: (_) =>
                          const Center(child: Icon(CupertinoIcons.volume_up)),
                      triggerBuilder: (_, toggle) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: toggle,
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(CupertinoIcons.volume_up),
                        ),
                      ),
                      contentBuilder: (_, close) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: GlassButton(label: 'Done', onTap: close),
                      ),
                    ),
                  ],
                );

                return Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24, right: 24),
                    child: SizedBox(
                      key: pillKey,
                      width: 116,
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (!overlayActive)
                            const Positioned.fill(
                              child: GlassContainer(child: SizedBox.expand()),
                            ),
                          IgnorePointer(
                            ignoring: overlayActive,
                            child: Opacity(
                              opacity: overlayActive ? 0 : 1,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: row,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            highContrast: false,
          ),
        );

        final pillRect = tester.getRect(find.byKey(pillKey));
        expect(pillRect.size, const Size(116, 44));
        expect(activeEvents, isEmpty);

        await tester.tap(find.byIcon(CupertinoIcons.volume_up));
        await tester.pump();
        expect(activeEvents, [true]);

        await tester.pump(const Duration(milliseconds: 55));
        final morphingRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(morphingRect.width, greaterThan(116.0));
        expect(morphingRect.width, lessThan(236.0));
        expect(morphingRect.right, closeTo(pillRect.right, 1.5));

        await tester.pumpAndSettle();
        final settledRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(settledRect.width, closeTo(236.0, 1.0));
        expect(settledRect.right, closeTo(pillRect.right, 1.5));
        expect(activeEvents, [true]);

        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(activeEvents, [true, false]);
      },
    );

    testWidgets(
      'GlassMorphPillHost coordinates nested GlassPopover morphing automatically',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 24, right: 24),
                child: GlassMorphPillHost(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(CupertinoIcons.captions_bubble),
                      ),
                      GlassPopover(
                        inPlaceMorph: true,
                        popoverWidth: 236,
                        popoverHeight: 160,
                        alignment: GlassMenuAlignment.bottomRight,
                        semanticLabel: 'Hosted Popover',
                        triggerBuilder: (_, toggle) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: toggle,
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(CupertinoIcons.volume_up),
                          ),
                        ),
                        contentBuilder: (_, close) => Padding(
                          padding: const EdgeInsets.all(16),
                          child: GlassButton(label: 'Close Host', onTap: close),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            highContrast: false,
          ),
        );

        final pillRect = tester.getRect(find.byType(GlassMorphPillHost));
        await tester.tap(find.byIcon(CupertinoIcons.volume_up));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));

        final morphingRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(morphingRect.width, greaterThan(pillRect.width));
        expect(morphingRect.right, closeTo(pillRect.right, 1.5));

        await tester.pumpAndSettle();
        expect(find.text('Close Host'), findsOneWidget);
        await tester.tap(find.text('Close Host'));
        await tester.pumpAndSettle();
        expect(find.text('Close Host'), findsNothing);
      },
    );
  });
}
