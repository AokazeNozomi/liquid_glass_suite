import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../test_harness.dart';

void main() {
  group('GlassContextMenu', () {
    testWidgets(
      'long press opens actions, emits impactMedium, and invokes selection',
      (tester) async {
        var acted = false;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            GlassContextMenu(
              actions: [
                GlassContextMenuAction(
                  child: const Text('Rename'),
                  onPressed: () => acted = true,
                ),
              ],
              child: const SizedBox(
                width: 160,
                height: 44,
                child: Center(child: Text('Vault Item')),
              ),
            ),
            feedback: feedback,
          ),
        );

        await tester.longPress(find.text('Vault Item'));
        await tester.pumpAndSettle();
        expect(find.text('Rename'), findsOneWidget);
        expect(feedback.events, [GlassFeedbackKind.impactMedium]);

        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
        expect(acted, isTrue);
      },
    );

    testWidgets('lifting a child with a GlobalKey avoids duplicate-key crash', (
      tester,
    ) async {
      final childKey = GlobalKey();
      await tester.pumpWidget(
        wrapApp(
          GlassContextMenu(
            actions: [
              GlassContextMenuAction(
                child: const Text('Open'),
                onPressed: () {},
              ),
            ],
            child: SizedBox(
              key: childKey,
              width: 160,
              height: 44,
              child: const Center(child: Text('Keyed Item')),
            ),
          ),
        ),
      );

      await tester.longPress(find.text('Keyed Item'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Open'), findsOneWidget);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(childKey), findsOneWidget);
    });

    testWidgets(
      'press-hold lift scales before commit, cancels cleanly, and respects reduceMotion',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            GlassContextMenu(
              actions: [
                GlassContextMenuAction(
                  child: const Text('Copy'),
                  onPressed: () {},
                ),
              ],
              child: const SizedBox(
                width: 160,
                height: 44,
                child: Center(child: Text('Hold Target')),
              ),
            ),
          ),
        );

        double maxScaleFor(String label) {
          final transforms = tester.widgetList<Transform>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(Transform),
            ),
          );
          var maxScale = 1.0;
          for (final t in transforms) {
            final s = t.transform.storage[0];
            if (s > maxScale) maxScale = s;
          }
          return maxScale;
        }

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Hold Target')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(maxScaleFor('Hold Target'), greaterThan(1.0));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsNothing);
        expect(maxScaleFor('Hold Target'), closeTo(1.0, 0.001));

        await tester.pumpWidget(
          wrapCupertinoApp(
            Center(
              child: GlassContextMenu(
                actions: [
                  GlassContextMenuAction(
                    child: const Text('Copy'),
                    onPressed: () {},
                  ),
                ],
                child: const SizedBox(
                  width: 160,
                  height: 44,
                  child: Center(child: Text('Reduced Target')),
                ),
              ),
            ),
            theme: const GlassThemeData(
              reduceMotion: true,
              feedback: NoopGlassFeedback(),
            ),
          ),
        );
        final reducedGesture = await tester.startGesture(
          tester.getCenter(find.text('Reduced Target')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(maxScaleFor('Reduced Target'), closeTo(1.0, 0.001));
        await reducedGesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('quick tap fires inner child onTap without opening menu', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapApp(
          GlassContextMenu(
            actions: [
              GlassContextMenuAction(
                child: const Text('Copy'),
                onPressed: () {},
              ),
            ],
            child: GestureDetector(
              onTap: () => tapped = true,
              child: const SizedBox(
                width: 160,
                height: 44,
                child: Center(child: Text('Tap Target')),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tap Target'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
      expect(find.text('Copy'), findsNothing);
    });

    testWidgets(
      'centers 250pt action card under trigger and preserves inline DefaultTextStyle',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            DefaultTextStyle(
              style: const TextStyle(
                fontSize: 14,
                color: CupertinoColors.label,
              ),
              child: GlassContextMenu(
                actions: [
                  GlassContextMenuAction(
                    child: const Text('Copy'),
                    onPressed: () {},
                  ),
                ],
                child: const SizedBox(
                  width: 160,
                  height: 44,
                  child: Center(child: Text('Touch and hold')),
                ),
              ),
            ),
          ),
        );

        final triggerCenterX = tester.getCenter(find.text('Touch and hold')).dx;

        await tester.longPress(find.text('Touch and hold'));
        await tester.pumpAndSettle();

        final cardPositioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.text('Copy'),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(cardPositioned.width, 250.0);
        final cardCenterX =
            (cardPositioned.left ?? 0) + (cardPositioned.width ?? 0) / 2;
        expect((cardCenterX - triggerCenterX).abs(), lessThan(2.0));

        final previewStyle = tester
            .widget<DefaultTextStyle>(
              find
                  .ancestor(
                    of: find.text('Touch and hold'),
                    matching: find.byType(DefaultTextStyle),
                  )
                  .first,
            )
            .style;
        expect(previewStyle.fontSize, 14.0);
      },
    );

    testWidgets(
      'preserves scoped RTL Directionality inside root overlay and previewBuilder',
      (tester) async {
        TextDirection? previewDirection;
        await tester.pumpWidget(
          wrapCupertinoApp(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: GlassContextMenu(
                    previewBuilder: (ctx) {
                      previewDirection = Directionality.of(ctx);
                      return const SizedBox(
                        width: 140,
                        height: 44,
                        child: Center(child: Text('RTL Preview')),
                      );
                    },
                    actions: [
                      GlassContextMenuAction(
                        icon: const Icon(CupertinoIcons.doc_on_doc),
                        child: const Text('Copy'),
                        onPressed: () {},
                      ),
                    ],
                    child: const SizedBox(
                      width: 140,
                      height: 44,
                      child: Center(child: Text('RTL Anchor')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.longPress(find.text('RTL Anchor'));
        await tester.pumpAndSettle();

        expect(previewDirection, TextDirection.rtl);
        final iconX = tester
            .getCenter(find.byIcon(CupertinoIcons.doc_on_doc))
            .dx;
        final labelX = tester.getCenter(find.text('Copy')).dx;
        expect(iconX, greaterThan(labelX));
      },
    );

    testWidgets(
      'GlassContextMenuAction pushing an opaque MaterialPageRoute leaves no zombie overlay',
      (tester) async {
        var routeTaps = 0;
        await tester.pumpWidget(
          GlassTheme(
            data: const GlassThemeData(
              profile: GlassOpticalProfile.clear,
              feedback: NoopGlassFeedback(),
            ),
            child: MaterialApp(
              theme: ThemeData.dark(),
              home: Scaffold(
                body: Builder(
                  builder: (hostCtx) => Center(
                    child: GlassContextMenu(
                      actions: [
                        GlassContextMenuAction(
                          child: const Text('Inspect'),
                          onPressed: () {
                            Navigator.of(hostCtx).push(
                              MaterialPageRoute<void>(
                                builder: (routeCtx) => Scaffold(
                                  body: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ElevatedButton(
                                          onPressed: () => routeTaps++,
                                          child: const Text('Inspect Action'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.of(routeCtx).pop(),
                                          child: const Text('Back'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      child: const SizedBox(
                        width: 160,
                        height: 44,
                        child: Center(child: Text('Hold Item')),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.longPress(find.text('Hold Item'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Inspect'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Inspect Action'));
        await tester.pump();
        expect(routeTaps, 1);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Hold Item'), findsOneWidget);
        expect(find.text('Inspect'), findsNothing);

        // Confirm context menu can still be reopened after popping back.
        await tester.longPress(find.text('Hold Item'));
        await tester.pumpAndSettle();
        expect(find.text('Inspect'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Inspect'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'disabling TickerMode while lifted remounts inline child and removes overlay cleanly',
      (tester) async {
        final tickersEnabled = ValueNotifier<bool>(true);
        addTearDown(tickersEnabled.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<bool>(
              valueListenable: tickersEnabled,
              builder: (_, enabled, _) => TickerMode(
                enabled: enabled,
                child: GlassContextMenu(
                  actions: [
                    GlassContextMenuAction(
                      child: const Text('Copy'),
                      onPressed: () {},
                    ),
                  ],
                  child: const SizedBox(
                    width: 160,
                    height: 44,
                    child: Center(child: Text('Lifted Item')),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.longPress(find.text('Lifted Item'));
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsOneWidget);

        tickersEnabled.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsNothing);
        expect(find.text('Lifted Item'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'disabling TickerMode while a GlobalKey child is lifted avoids duplicate-key crash',
      (tester) async {
        final childKey = GlobalKey();
        final tickersEnabled = ValueNotifier<bool>(true);
        addTearDown(tickersEnabled.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<bool>(
              valueListenable: tickersEnabled,
              builder: (_, enabled, _) => TickerMode(
                enabled: enabled,
                child: GlassContextMenu(
                  actions: [
                    GlassContextMenuAction(
                      child: const Text('Copy'),
                      onPressed: () {},
                    ),
                  ],
                  child: SizedBox(
                    key: childKey,
                    width: 160,
                    height: 44,
                    child: const Center(child: Text('Keyed Lifted Item')),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.longPress(find.text('Keyed Lifted Item'));
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsOneWidget);

        tickersEnabled.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsNothing);
        expect(find.byKey(childKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'reparenting a keyed GlassContextMenu in the same frame TickerMode disables avoids duplicate-key crash',
      (tester) async {
        final menuKey = GlobalKey();
        final childKey = GlobalKey();
        final state = ValueNotifier<({bool enabled, bool reparent})>((
          enabled: true,
          reparent: false,
        ));
        addTearDown(state.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<({bool enabled, bool reparent})>(
              valueListenable: state,
              builder: (_, value, _) {
                final menu = GlassContextMenu(
                  key: menuKey,
                  actions: [
                    GlassContextMenuAction(
                      child: const Text('Copy'),
                      onPressed: () {},
                    ),
                  ],
                  child: SizedBox(
                    key: childKey,
                    width: 160,
                    height: 44,
                    child: const Center(child: Text('Reparented Lifted Item')),
                  ),
                );
                return TickerMode(
                  enabled: value.enabled,
                  child: value.reparent
                      ? Padding(padding: const EdgeInsets.all(8), child: menu)
                      : menu,
                );
              },
            ),
          ),
        );

        await tester.longPress(find.text('Reparented Lifted Item'));
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsOneWidget);

        state.value = (enabled: false, reparent: true);
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsNothing);
        expect(find.byKey(childKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
