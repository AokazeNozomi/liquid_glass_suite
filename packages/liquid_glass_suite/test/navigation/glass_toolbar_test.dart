import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassToolbar', () {
    testWidgets(
      'renders multiple floating clusters inside one BackdropGroup with solid nested style',
      (tester) async {
        final capturedStyles = <GlassSurfaceStyle>[];
        await tester.pumpWidget(
          wrapCupertinoApp(
            Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 390,
                child: GlassToolbar(
                  semanticLabel: 'Editor actions',
                  clusters: [
                    GlassToolbarCluster(
                      semanticLabel: 'Navigation',
                      children: [
                        Builder(
                          builder: (ctx) {
                            capturedStyles.add(
                              InheritedGlassSurfaceStyle.of(ctx),
                            );
                            return GlassIconButton(
                              size: 36,
                              icon: const Icon(CupertinoIcons.chevron_back),
                              semanticLabel: 'Previous',
                              onPressed: () {},
                            );
                          },
                        ),
                        Builder(
                          builder: (ctx) {
                            capturedStyles.add(
                              InheritedGlassSurfaceStyle.of(ctx),
                            );
                            return GlassIconButton(
                              size: 36,
                              icon: const Icon(CupertinoIcons.chevron_forward),
                              semanticLabel: 'Next',
                              onPressed: () {},
                            );
                          },
                        ),
                      ],
                    ),
                    GlassToolbarCluster(
                      semanticLabel: 'Compose actions',
                      children: [
                        Builder(
                          builder: (ctx) {
                            capturedStyles.add(
                              InheritedGlassSurfaceStyle.of(ctx),
                            );
                            return GlassIconButton(
                              size: 36,
                              icon: const Icon(CupertinoIcons.square_pencil),
                              semanticLabel: 'Compose',
                              onPressed: () {},
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(capturedStyles, everyElement(equals(GlassSurfaceStyle.solid)));
        expect(capturedStyles, hasLength(3));
        expect(find.bySemanticsLabel('Editor actions'), findsOneWidget);
        expect(find.bySemanticsLabel('Navigation'), findsOneWidget);
        expect(find.bySemanticsLabel('Compose actions'), findsOneWidget);
        expect(find.bySemanticsLabel('Compose'), findsOneWidget);

        // Two top-level cluster GlassContainers with distinct horizontal positions.
        final prevX = tester.getCenter(find.bySemanticsLabel('Previous')).dx;
        final composeX = tester.getCenter(find.bySemanticsLabel('Compose')).dx;
        expect(prevX, lessThan(composeX));
      },
    );

    testWidgets(
      'applies colors.accent to prominent cluster when tintColor is null',
      (tester) async {
        const customAccent = Color(0xFFFF6B00);
        await tester.pumpWidget(
          wrapCupertinoApp(
            Align(
              alignment: Alignment.bottomCenter,
              child: GlassToolbar(
                clusters: [
                  GlassToolbarCluster(
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.trash),
                        semanticLabel: 'Delete',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  GlassToolbarCluster(
                    prominent: true,
                    children: [
                      GlassIconButton(
                        icon: const Icon(CupertinoIcons.checkmark),
                        semanticLabel: 'Done',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  GlassToolbarCluster(
                    prominent: true,
                    tintColor: const Color(0xFF34C759),
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.share),
                        semanticLabel: 'Share',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
            theme: const GlassThemeData(accentColor: customAccent),
          ),
        );

        final clusterContainers = tester
            .widgetList<GlassContainer>(find.byType(GlassContainer))
            .where((c) => c.child is InheritedGlassSurfaceStyle)
            .toList();
        expect(clusterContainers, hasLength(3));
        expect(clusterContainers[0].tintColor, isNull);
        expect(clusterContainers[1].tintColor, customAccent);
        expect(clusterContainers[2].tintColor, const Color(0xFF34C759));
        // Nested GlassIconButtons inherit plain style (no inner GlassContainer).
        expect(
          find.descendant(
            of: find.byType(InheritedGlassSurfaceStyle),
            matching: find.byType(GlassContainer),
          ),
          findsNothing,
        );
        // Single-item clusters stay circular (48x48) and prominent cluster
        // forces white icon foreground even in Light mode.
        final prominentContainer = find
            .ancestor(
              of: find.byIcon(CupertinoIcons.checkmark),
              matching: find.byType(GlassContainer),
            )
            .first;
        final prominentRect = tester.getRect(prominentContainer);
        expect(prominentRect.width, closeTo(48.0, 0.5));
        expect(prominentRect.height, closeTo(48.0, 0.5));
        final checkIconTheme = tester.widget<IconTheme>(
          find
              .ancestor(
                of: find.byIcon(CupertinoIcons.checkmark),
                matching: find.byType(IconTheme),
              )
              .first,
        );
        expect(checkIconTheme.data.color, CupertinoColors.white);
      },
    );

    testWidgets(
      'works under both bounded and unbounded horizontal constraints',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: GlassToolbar(
                clusters: [
                  GlassToolbarCluster(
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.bold),
                        semanticLabel: 'Bold',
                        onPressed: () {},
                      ),
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.italic),
                        semanticLabel: 'Italic',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  GlassToolbarCluster(
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.text_alignleft),
                        semanticLabel: 'Align',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel('Bold'), findsOneWidget);
        expect(find.bySemanticsLabel('Align'), findsOneWidget);

        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 390,
              child: GlassToolbar(
                alignment: MainAxisAlignment.center,
                clusters: [
                  GlassToolbarCluster(
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.bookmark),
                        semanticLabel: 'Bookmark',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  GlassToolbarCluster(
                    children: [
                      GlassIconButton(
                        size: 36,
                        icon: const Icon(CupertinoIcons.share),
                        semanticLabel: 'Share',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('mirrors cluster order in RTL and honors position safe areas', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: wrapCupertinoApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: GlassToolbar(
                  position: GlassToolbarPosition.bottom,
                  clusters: [
                    GlassToolbarCluster(
                      children: [
                        GlassIconButton(
                          size: 36,
                          icon: const Icon(CupertinoIcons.house),
                          semanticLabel: 'First',
                          onPressed: () {},
                        ),
                      ],
                    ),
                    GlassToolbarCluster(
                      children: [
                        GlassIconButton(
                          size: 36,
                          icon: const Icon(CupertinoIcons.gear),
                          semanticLabel: 'Second',
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final firstX = tester.getCenter(find.bySemanticsLabel('First')).dx;
      final secondX = tester.getCenter(find.bySemanticsLabel('Second')).dx;
      expect(firstX, greaterThan(secondX));

      final safeArea = tester.widget<SafeArea>(find.byType(SafeArea));
      expect(safeArea.top, isFalse);
      expect(safeArea.bottom, isTrue);

      await tester.pumpWidget(
        wrapCupertinoApp(
          GlassToolbar(
            position: GlassToolbarPosition.top,
            clusters: [
              GlassToolbarCluster(
                children: [
                  GlassIconButton(
                    size: 36,
                    icon: const Icon(CupertinoIcons.add),
                    semanticLabel: 'Add',
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      final topSafeArea = tester.widget<SafeArea>(find.byType(SafeArea));
      expect(topSafeArea.top, isTrue);
      expect(topSafeArea.bottom, isFalse);
    });

    testWidgets(
      'mounts zero LiquidGlass or BackdropFilter under reduceTransparency',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassToolbar(
              clusters: [
                GlassToolbarCluster(
                  children: [
                    GlassIconButton(
                      size: 36,
                      icon: const Icon(CupertinoIcons.play),
                      semanticLabel: 'Play',
                      onPressed: () {},
                    ),
                    GlassIconButton(
                      size: 36,
                      icon: const Icon(CupertinoIcons.forward),
                      semanticLabel: 'Forward',
                      onPressed: () {},
                    ),
                  ],
                ),
                GlassToolbarCluster(
                  prominent: true,
                  children: [
                    GlassIconButton(
                      size: 36,
                      icon: const Icon(CupertinoIcons.checkmark),
                      semanticLabel: 'Save',
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
            theme: const GlassThemeData(
              reduceTransparency: true,
              highContrast: true,
            ),
          ),
        );

        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassLayer), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
