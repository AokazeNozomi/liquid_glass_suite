import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassNavigationBar', () {
    testWidgets(
      'renders inline mode with centered title, subtitle, and header semantics in pure CupertinoApp',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            const Align(
              alignment: Alignment.topCenter,
              child: GlassNavigationBar(
                title: Text('Library'),
                subtitle: Text('42 items'),
              ),
            ),
          ),
        );

        expect(find.text('Library'), findsOneWidget);
        expect(find.text('42 items'), findsOneWidget);
        expect(find.byType(BackdropGroup), findsOneWidget);

        final titleText = tester.widget<Text>(find.text('Library'));
        expect(titleText.maxLines, isNull); // Inherited via DefaultTextStyle
        final style = DefaultTextStyle.of(tester.element(find.text('Library')))
            .style;
        expect(style.fontSize, 17);
        expect(style.fontWeight, FontWeight.w600);

        final semanticsNode = tester.getSemantics(find.text('Library'));
        expect(semanticsNode.flagsCollection.isHeader, isTrue);
      },
    );

    testWidgets(
      'collapses largeTitle via explicit collapseProgress (0.0, 0.5, 1.0)',
      (tester) async {
        Future<void> pumpAt(double progress) {
          return tester.pumpWidget(
            wrapCupertinoApp(
              Align(
                alignment: Alignment.topCenter,
                child: GlassNavigationBar(
                  style: GlassNavigationBarStyle.largeTitle,
                  title: const Text('Discover'),
                  collapseProgress: progress,
                ),
              ),
            ),
          );
        }

        await pumpAt(0.0);
        final alignsAtZero = tester
            .widgetList<Align>(find.byType(Align))
            .where((a) => a.heightFactor != null)
            .toList();
        expect(alignsAtZero.single.heightFactor, closeTo(1.0, 0.001));
        final opacitiesAtZero = tester
            .widgetList<Opacity>(find.byType(Opacity))
            .map((o) => o.opacity)
            .toList();
        expect(opacitiesAtZero, contains(closeTo(0.0, 0.001)));

        await pumpAt(0.5);
        final alignsAtHalf = tester
            .widgetList<Align>(find.byType(Align))
            .where((a) => a.heightFactor != null)
            .toList();
        expect(alignsAtHalf.single.heightFactor, closeTo(0.5, 0.001));
        final opacitiesAtHalf = tester
            .widgetList<Opacity>(find.byType(Opacity))
            .map((o) => o.opacity)
            .toList();
        expect(
          opacitiesAtHalf,
          containsAll([
            closeTo(0.0909, 0.01), // inline (0.5 - 0.45) / 0.55
            closeTo(0.0909, 0.01), // large 1 - 0.5 / 0.55
          ]),
        );

        await pumpAt(1.0);
        final alignsAtOne = tester
            .widgetList<Align>(find.byType(Align))
            .where((a) => a.heightFactor != null)
            .toList();
        expect(alignsAtOne.single.heightFactor, closeTo(0.0, 0.001));
        final opacitiesAtOne = tester
            .widgetList<Opacity>(find.byType(Opacity))
            .map((o) => o.opacity)
            .toList();
        // Large title faded out; inline title at full opacity (no Opacity wrap).
        expect(opacitiesAtOne, contains(closeTo(0.0, 0.001)));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'collapses largeTitle from GlassScrollChromeScope and handles collapseDistance <= 0',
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
                        SizedBox(height: 60, child: Text('Row $i')),
                  ),
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: GlassNavigationBar(
                      style: GlassNavigationBarStyle.largeTitle,
                      title: Text('Inbox'),
                      collapseDistance: 44,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        double largeTitleHeightFactor() => tester
            .widgetList<Align>(find.byType(Align))
            .where((a) => a.heightFactor != null)
            .single
            .heightFactor!;

        expect(largeTitleHeightFactor(), closeTo(1.0, 0.001));

        scroll.jumpTo(22);
        await tester.pump();
        expect(largeTitleHeightFactor(), closeTo(0.5, 0.01));

        scroll.jumpTo(120);
        await tester.pump();
        expect(largeTitleHeightFactor(), closeTo(0.0, 0.001));

        // Zero/negative collapseDistance steps immediately when scrolled.
        final stepController = GlassScrollChromeController();
        addTearDown(stepController.dispose);
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassScrollChromeScope(
              controller: stepController,
              child: const Align(
                alignment: Alignment.topCenter,
                child: GlassNavigationBar(
                  style: GlassNavigationBarStyle.largeTitle,
                  title: Text('Instant'),
                  collapseDistance: 0,
                ),
              ),
            ),
          ),
        );
        expect(largeTitleHeightFactor(), closeTo(1.0, 0.001));
        stepController.value = const GlassScrollChromeState(scrollOffset: 1);
        await tester.pump();
        expect(largeTitleHeightFactor(), closeTo(0.0, 0.001));
      },
    );

    testWidgets(
      'implies back button when pushed, pops on tap, and mirrors chevron in RTL',
      (tester) async {
        final navKey = GlobalKey<NavigatorState>();

        Future<void> pumpNav(TextDirection direction) async {
          await tester.pumpWidget(
            CupertinoApp(
              builder: (context, child) => Directionality(
                textDirection: direction,
                child: GlassTheme(data: const GlassThemeData(), child: child!),
              ),
              navigatorKey: navKey,
              home: CupertinoPageScaffold(
                child: Center(
                  child: CupertinoButton(
                    child: const Text('Push'),
                    onPressed: () {
                      navKey.currentState!.push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const CupertinoPageScaffold(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: GlassNavigationBar(title: Text('Detail')),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        }

        await pumpNav(TextDirection.ltr);
        expect(find.bySemanticsLabel('Back'), findsNothing);

        await tester.tap(find.text('Push'));
        await tester.pumpAndSettle();
        expect(find.text('Detail'), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.chevron_back), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.chevron_forward), findsNothing);

        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Detail'), findsNothing);
        expect(find.text('Push'), findsOneWidget);

        await pumpNav(TextDirection.rtl);
        await tester.tap(find.text('Push'));
        await tester.pumpAndSettle();
        expect(find.byIcon(CupertinoIcons.chevron_forward), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.chevron_back), findsNothing);
      },
    );

    testWidgets(
      'groups multiple trailing actions into one GlassContainer with solid surface style inside one BackdropGroup',
      (tester) async {
        final styles = <GlassSurfaceStyle>[];
        await tester.pumpWidget(
          wrapCupertinoApp(
            Align(
              alignment: Alignment.topCenter,
              child: GlassNavigationBar(
                title: const Text('Photos'),
                leading: GlassIconButton(
                  icon: const Icon(CupertinoIcons.sidebar_left),
                  semanticLabel: 'Sidebar',
                  onPressed: () {},
                ),
                trailing: [
                  Builder(
                    builder: (ctx) {
                      styles.add(InheritedGlassSurfaceStyle.of(ctx));
                      return GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.square_arrow_up),
                        semanticLabel: 'Share',
                        onPressed: () {},
                      );
                    },
                  ),
                  Builder(
                    builder: (ctx) {
                      styles.add(InheritedGlassSurfaceStyle.of(ctx));
                      return GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.ellipsis),
                        semanticLabel: 'More',
                        onPressed: () {},
                      );
                    },
                  ),
                ],
                bottom: const GlassSearchBar(placeholder: 'Filter'),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(styles, [GlassSurfaceStyle.solid, GlassSurfaceStyle.solid]);
        // Only the grouped trailing container uses GlassContainer inside
        // trailing; nested GlassIconButtons inherit GlassButtonStyle.plain.
        expect(find.byType(InheritedGlassSurfaceStyle), findsOneWidget);
        expect(find.byType(InheritedGlassButtonStyle), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(InheritedGlassSurfaceStyle),
            matching: find.byType(GlassContainer),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'mounts zero LiquidGlass or BackdropFilter under reduceTransparency and avoids overflow under reduceMotion + 2.0x text scaling',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
              reduceMotion: true,
            ),
            child: wrapCupertinoApp(
              Align(
                alignment: Alignment.topCenter,
                child: GlassNavigationBar(
                  style: GlassNavigationBarStyle.largeTitle,
                  title: const Text('Very Long Navigation Bar Title'),
                  subtitle: const Text('Updated just moments ago'),
                  leading: GlassIconButton(
                    icon: const Icon(CupertinoIcons.chevron_back),
                    semanticLabel: 'Back',
                    onPressed: () {},
                  ),
                  trailing: [
                    GlassIconButton(
                      size: 36,
                      icon: const Icon(CupertinoIcons.add),
                      semanticLabel: 'Add',
                      onPressed: () {},
                    ),
                    GlassIconButton(
                      size: 36,
                      icon: const Icon(CupertinoIcons.ellipsis),
                      semanticLabel: 'More',
                      onPressed: () {},
                    ),
                  ],
                  collapseProgress: 0.5,
                ),
              ),
              theme: const GlassThemeData(
                reduceTransparency: true,
                reduceMotion: true,
                highContrast: true,
              ),
            ),
          ),
        );

        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassLayer), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);

        // Verify no Opacity widget wraps any LiquidGlass in normal mode either.
        await tester.pumpWidget(
          wrapCupertinoApp(
            const Align(
              alignment: Alignment.topCenter,
              child: GlassNavigationBar(
                style: GlassNavigationBarStyle.largeTitle,
                title: Text('Normal'),
                collapseProgress: 0.5,
              ),
            ),
          ),
        );
        for (final opacityElement in find.byType(Opacity).evaluate()) {
          expect(
            find.descendant(
              of: find.byWidget(opacityElement.widget),
              matching: find.byType(LiquidGlass),
            ),
            findsNothing,
          );
        }
      },
    );

    testWidgets(
      'does not show auto back button on root route when another route is pushed above it',
      (tester) async {
        final navKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: navKey,
            builder: (context, child) =>
                GlassTheme(data: const GlassThemeData(), child: child!),
            home: const CupertinoPageScaffold(
              child: Align(
                alignment: Alignment.topCenter,
                child: GlassNavigationBar(title: Text('Root')),
              ),
            ),
          ),
        );
        expect(find.bySemanticsLabel('Back'), findsNothing);

        navKey.currentState!.push(
          CupertinoPageRoute<void>(
            builder: (_) =>
                const CupertinoPageScaffold(child: Center(child: Text('Top'))),
          ),
        );
        await tester.pumpAndSettle();
        // Rebuild root route underneath top route.
        navKey.currentState!.context.visitAncestorElements((e) {
          e.markNeedsBuild();
          return false;
        });
        await tester.pump();
        expect(
          find.bySemanticsLabel('Back', skipOffstage: false),
          findsNothing,
        );
      },
    );

    testWidgets(
      'inline bar does not rebuild bottom on scroll and largeTitle emits single header semantics at midpoint 0.5',
      (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        var bottomBuilds = 0;

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassScrollChromeScope(
              child: Stack(
                children: [
                  ListView.builder(
                    controller: scroll,
                    itemCount: 30,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 60, child: Text('R$i')),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: GlassNavigationBar(
                      style: GlassNavigationBarStyle.inline,
                      title: const Text('Inline'),
                      bottom: _RebuildProbe(onBuild: () => bottomBuilds++),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(bottomBuilds, 1);

        scroll.jumpTo(80);
        await tester.pump();
        scroll.jumpTo(160);
        await tester.pump();
        expect(bottomBuilds, 1);

        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrapCupertinoApp(
            const Align(
              alignment: Alignment.topCenter,
              child: GlassNavigationBar(
                style: GlassNavigationBarStyle.largeTitle,
                title: Text('Midpoint'),
                collapseProgress: 0.5,
              ),
            ),
          ),
        );
        expect(find.bySemanticsLabel('Midpoint'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets(
      'supports groupTrailing: false and largeTitle in RTL dark highContrast',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: Align(
                alignment: Alignment.topCenter,
                child: GlassNavigationBar(
                  style: GlassNavigationBarStyle.largeTitle,
                  title: const Text('الألبوم'),
                  groupTrailing: false,
                  collapseProgress: 0.0,
                  trailing: [
                    GlassIconButton(
                      icon: const Icon(CupertinoIcons.add),
                      semanticLabel: 'Add',
                      onPressed: () {},
                    ),
                    GlassIconButton(
                      icon: const Icon(CupertinoIcons.ellipsis),
                      semanticLabel: 'More',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(
              brightness: Brightness.dark,
              highContrast: true,
            ),
          ),
        );
        expect(find.byType(InheritedGlassSurfaceStyle), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _RebuildProbe extends StatelessWidget {
  const _RebuildProbe({required this.onBuild});

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const SizedBox(height: 20);
  }
}
