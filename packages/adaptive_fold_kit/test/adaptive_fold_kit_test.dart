import 'dart:ui' as ui;

import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('AdaptiveLayoutSpec uses bottom dock on phones & portrait iPads, sidebar on landscape/desktop', () {
    final duoFolded = AdaptiveLayoutSpec.fromSize(const Size(466, 678));
    expect(duoFolded.usesBottomDock, isTrue);
    expect(duoFolded.isShortHeight, isTrue);

    final duoUnfolded = AdaptiveLayoutSpec.fromSize(const Size(626, 890));
    expect(duoUnfolded.usesBottomDock, isTrue);
    expect(duoUnfolded.centeredBottomDock, isTrue);

    final ipadPortrait = AdaptiveLayoutSpec.fromSize(const Size(1032, 1376));
    expect(ipadPortrait.usesBottomDock, isTrue);
    expect(ipadPortrait.centeredBottomDock, isTrue);
    expect(ipadPortrait.showInlineCollections, isTrue);

    final ipadLandscape = AdaptiveLayoutSpec.fromSize(const Size(1376, 1032));
    expect(ipadLandscape.usesSidebar, isTrue);

    final ipad1024 = AdaptiveLayoutSpec.fromSize(const Size(1024, 768));
    expect(ipad1024.usesSidebar, isTrue);
  });

  test(
    'FoldPostureGeometry classifies Tabletop and Book Pose hinges safely',
    () {
      final tabletop = FoldPostureGeometry.fromDisplayFeatures(const [
        ui.DisplayFeature(
          bounds: Rect.fromLTWH(0, 437, 626, 16),
          type: ui.DisplayFeatureType.hinge,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ]);
      expect(tabletop.isTabletop, isTrue);

      final book = FoldPostureGeometry.fromDisplayFeatures(const [
        ui.DisplayFeature(
          bounds: Rect.fromLTWH(437, 0, 16, 626),
          type: ui.DisplayFeatureType.fold,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ]);
      expect(book.isBookHalfOpened, isTrue);
    },
  );

  testWidgets(
    'GlassIcon and GlassTheme.colorsOf resolve distinct Light & Dark colors',
    (tester) async {
      late GlassColors darkColors;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (ctx) {
              darkColors = GlassTheme.colorsOf(ctx);
              return Scaffold(
                body: Center(
                  child: GlassIcon.lasso(size: 20, semanticLabel: 'Lasso'),
                ),
              );
            },
          ),
        ),
      );
      expect(find.bySemanticsLabel('Lasso'), findsOneWidget);

      late GlassColors lightColors;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Builder(
            builder: (ctx) {
              lightColors = GlassTheme.colorsOf(ctx);
              return Scaffold(
                body: Center(
                  child: GlassIcon.lasso(size: 20, semanticLabel: 'Lasso'),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Lasso'), findsOneWidget);
      expect(darkColors.labelPrimary, isNot(equals(lightColors.labelPrimary)));
      expect(darkColors.scrimBarrier, isNot(equals(lightColors.scrimBarrier)));

      late GlassColors cupertinoDarkColors;
      late GlassColors cupertinoLightColors;
      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.dark),
          home: Builder(
            builder: (ctx) {
              cupertinoDarkColors = GlassTheme.colorsOf(ctx);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.light),
          home: Builder(
            builder: (ctx) {
              cupertinoLightColors = GlassTheme.colorsOf(ctx);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(
        cupertinoDarkColors.labelPrimary,
        isNot(equals(cupertinoLightColors.labelPrimary)),
      );
    },
  );

  test('AdaptiveLayoutSpec value equality covers all fields', () {
    final a = AdaptiveLayoutSpec.fromSize(const Size(1032, 1376));
    final b = AdaptiveLayoutSpec.fromSize(const Size(1032, 1376));
    final c = AdaptiveLayoutSpec.fromSize(const Size(1376, 1032));
    expect(a, equals(b));
    expect(a.hashCode, equals(b.hashCode));
    expect(a, isNot(equals(c)));
  });

  testWidgets('showFoldAwareGlassModal opens GlassModalSheet on flat screens', (
    tester,
  ) async {
    await tester.pumpWidget(
      GlassTheme(
        data: const GlassThemeData(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showFoldAwareGlassModal<void>(
                    context: ctx,
                    builder: (_) => const Text('Modal Content'),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Modal Content'), findsOneWidget);
  });

  testWidgets(
    'FoldSafeCenter pins callout to top pane above horizontal hinge in Tabletop pose',
    (tester) async {
      tester.view.physicalSize = const Size(626, 890);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const tabletop = FoldPostureGeometry(
        posture: FoldPosture.tabletop,
        hingeBounds: Rect.fromLTWH(0, 437, 626, 16),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: FoldSafeCenter(
              postureOverride: tabletop,
              topClearance: 60,
              child: SizedBox(height: 100, child: Text('Empty Box')),
            ),
          ),
        ),
      );
      final tabletopRect = tester.getRect(find.text('Empty Box'));
      expect(tabletopRect.bottom, lessThan(437.0));
      expect(tabletopRect.top, greaterThanOrEqualTo(60.0));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: FoldSafeCenter(
              postureOverride: FoldPostureGeometry(posture: FoldPosture.flat),
              topClearance: 60,
              child: SizedBox(height: 100, child: Text('Empty Box')),
            ),
          ),
        ),
      );
      final flatCenterY = tester.getCenter(find.text('Empty Box')).dy;
      expect(flatCenterY, closeTo(445.0, 2.0));
    },
  );

  testWidgets(
    'FannedFolderCard renders 3A Soft Blur multi-preview collage (0, 1, 2, 3, 4 images) with Light/Dark support',
    (tester) async {
      expect(FannedFolderCard.defaultAspectRatio, equals(0.90));
      expect(FannedFolderCard.defaultCornerRadius, equals(10.0));

      Future<void> pumpFolder({
        ThemeData? theme,
        Widget? frontPreview,
        List<Widget> previews = const [],
        Widget? emptyEmblem,
        required int itemCount,
        double cornerRadius = FannedFolderCard.defaultCornerRadius,
        VoidCallback? onTap,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme ?? ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: FannedFolderCard(
                    title: 'Trips',
                    itemCount: itemCount,
                    frontPreview: frontPreview,
                    previews: previews,
                    emptyEmblem: emptyEmblem,
                    cornerRadius: cornerRadius,
                    onTap: onTap,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Dark empty state — ShaderMask + BackdropFilter soft blur, no LiquidGlass
      await pumpFolder(
        theme: ThemeData.dark(),
        emptyEmblem: const Icon(Icons.folder, key: ValueKey('empty-emblem')),
        itemCount: 0,
        cornerRadius: 14.0,
      );
      expect(find.byKey(const ValueKey('empty-emblem')), findsOneWidget);
      expect(find.bySemanticsLabel('Trips, 0 items'), findsOneWidget);
      expect(find.text('Trips'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.byType(ShaderMask), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(GlassContainer), findsNothing);
      final darkClip = tester.widget<ClipRSuperellipse>(
        find.descendant(
          of: find.byType(FannedFolderCard),
          matching: find.byType(ClipRSuperellipse),
        ),
      );
      expect(darkClip.borderRadius, equals(BorderRadius.circular(14.0)));
      expect(
        tester.widget<Text>(find.text('Trips')).style?.color,
        equals(Colors.white),
      );

      // Light empty state — dark label text over light soft-blur fade
      await pumpFolder(
        theme: ThemeData.light(),
        emptyEmblem: const Icon(Icons.folder, key: ValueKey('empty-emblem')),
        itemCount: 0,
        cornerRadius: 6.0,
      );
      expect(
        tester.widget<Text>(find.text('Trips')).style?.color,
        equals(GlassColors.light.labelPrimary),
      );

      // Single frontPreview cover + onTap
      var tapped = false;
      await pumpFolder(
        theme: ThemeData.light(),
        frontPreview: const ColoredBox(
          key: ValueKey('front-cover'),
          color: Colors.blue,
        ),
        itemCount: 1,
        onTap: () => tapped = true,
      );
      expect(find.byKey(const ValueKey('front-cover')), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Trips')).style?.color,
        equals(Colors.white),
      );
      await tester.tap(find.byType(FannedFolderCard));
      expect(tapped, isTrue);

      // 2-up, 3-up, and 4-up collages render up to 4 previews simultaneously
      await pumpFolder(
        previews: const [
          ColoredBox(key: ValueKey('p0'), color: Colors.red),
          ColoredBox(key: ValueKey('p1'), color: Colors.green),
        ],
        itemCount: 2,
      );
      expect(find.byKey(const ValueKey('p0')), findsOneWidget);
      expect(find.byKey(const ValueKey('p1')), findsOneWidget);

      await pumpFolder(
        previews: const [
          ColoredBox(key: ValueKey('b0'), color: Colors.red),
          ColoredBox(key: ValueKey('b1'), color: Colors.green),
          ColoredBox(key: ValueKey('b2'), color: Colors.blue),
        ],
        itemCount: 3,
      );
      expect(find.byKey(const ValueKey('b0')), findsOneWidget);
      expect(find.byKey(const ValueKey('b1')), findsOneWidget);
      expect(find.byKey(const ValueKey('b2')), findsOneWidget);

      await pumpFolder(
        previews: const [
          ColoredBox(key: ValueKey('m0'), color: Colors.red),
          ColoredBox(key: ValueKey('m1'), color: Colors.green),
          ColoredBox(key: ValueKey('m2'), color: Colors.blue),
          ColoredBox(key: ValueKey('m3'), color: Colors.orange),
          ColoredBox(key: ValueKey('m4'), color: Colors.purple),
        ],
        itemCount: 5,
      );
      expect(find.byKey(const ValueKey('m0')), findsOneWidget);
      expect(find.byKey(const ValueKey('m1')), findsOneWidget);
      expect(find.byKey(const ValueKey('m2')), findsOneWidget);
      expect(find.byKey(const ValueKey('m3')), findsOneWidget);
      expect(find.byKey(const ValueKey('m4')), findsNothing);
      expect(find.bySemanticsLabel('Trips, 5 items'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    },
  );

  testWidgets(
    'MinimalistMasonryGrid renders optional header with accurate scroll virtualization',
    (tester) async {
      tester.view.physicalSize = const Size(420, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: MinimalistMasonryGrid(
                controller: controller,
                columns: 2,
                spacing: 8,
                cacheExtent: 0,
                padding: const EdgeInsets.all(14),
                headerSpacing: 14,
                header: const SizedBox(
                  height: 76,
                  child: Text('Folder Shelf', key: ValueKey('shelf-header')),
                ),
                itemCount: 20,
                itemAspectRatio: (_) => 1.0,
                itemBuilder: (_, index) => SizedBox.expand(
                  key: ValueKey('tile-$index'),
                  child: Text('Item $index'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('shelf-header')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile-19')), findsNothing);

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();

      expect(find.byKey(const ValueKey('tile-19')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile-0')), findsNothing);
    },
  );

  testWidgets(
    'MinimalistMasonryGrid renders header-only state cleanly when itemCount is 0',
    (tester) async {
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: MinimalistMasonryGrid(
                headerSpacing: 14,
                header: const SizedBox(height: 76, child: Text('Only Folders')),
                itemCount: 0,
                itemAspectRatio: (_) => 1.0,
                itemBuilder: (_, index) => Text('Item $index'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Only Folders'), findsOneWidget);
      expect(find.byType(SizedBox).evaluate().isNotEmpty, isTrue);
    },
  );

  testWidgets(
    'GlassPinchColumnZoom supports macOS/desktop trackpad pan-zoom pinch',
    (tester) async {
      var columns = 4;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (ctx, setState) => Scaffold(
              body: GlassPinchColumnZoom(
                columns: columns,
                minColumns: 2,
                maxColumns: 8,
                onColumnsChanged: (next) => setState(() => columns = next),
                child: const SizedBox.expand(child: Text('Pinch Surface')),
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.text('Pinch Surface'));

      // Send native trackpad pan-zoom pinch outward (expand tiles -> fewer cols)
      tester.binding.handlePointerEvent(
        PointerPanZoomStartEvent(position: center, pointer: 71),
      );
      tester.binding.handlePointerEvent(
        PointerPanZoomUpdateEvent(position: center, pointer: 71, scale: 1.25),
      );
      tester.binding.handlePointerEvent(
        PointerPanZoomEndEvent(position: center, pointer: 71),
      );
      await tester.pump();
      expect(columns, equals(3));

      // Pinch inward (shrink tiles -> more cols)
      tester.binding.handlePointerEvent(
        PointerPanZoomStartEvent(position: center, pointer: 72),
      );
      tester.binding.handlePointerEvent(
        PointerPanZoomUpdateEvent(position: center, pointer: 72, scale: 0.78),
      );
      tester.binding.handlePointerEvent(
        PointerPanZoomEndEvent(position: center, pointer: 72),
      );
      await tester.pump();
      expect(columns, equals(4));
    },
  );

  testWidgets('HingeSplitDeckLayout stays bounded inside padded containers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(626, 890);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const tabletop = FoldPostureGeometry(
      posture: FoldPosture.tabletop,
      hingeBounds: Rect.fromLTWH(0, 437, 626, 16),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(40),
            child: SizedBox(
              height: 450,
              child: HingeSplitDeckLayout(
                postureOverride: tabletop,
                primaryPane: ColoredBox(color: Colors.blue),
                secondaryDeck: ColoredBox(color: Colors.green),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    const book = FoldPostureGeometry(
      posture: FoldPosture.bookHalfOpened,
      hingeBounds: Rect.fromLTWH(300, 0, 16, 890),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(40),
            child: SizedBox(
              width: 320,
              child: HingeSplitDeckLayout(
                postureOverride: book,
                primaryPane: ColoredBox(color: Colors.blue),
                secondaryDeck: ColoredBox(color: Colors.green),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'GlassFloatingProgressPill shows determinate 100% ring at progress 1.0',
    (tester) async {
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: Center(
                child: GlassFloatingProgressPill(
                  visible: true,
                  label: 'Exporting',
                  progress: 1.0,
                ),
              ),
            ),
          ),
        ),
      );
      final ring = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(ring.value, equals(1.0));
      expect(find.text('Exporting · 100%'), findsOneWidget);
    },
  );

  testWidgets(
    'showGlassAlertConfirmation and showGlassTextPromptDialog pop without popping nested Navigator',
    (tester) async {
      bool? confirmed;
      String? prompted;
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => const Text('Nested Root'),
              ),
              onGenerateInitialRoutes: (_, _) => [
                MaterialPageRoute<void>(
                  builder: (_) => const Text('Nested Root'),
                ),
                MaterialPageRoute<void>(
                  builder: (nestedCtx) => Scaffold(
                    body: Column(
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            confirmed = await showGlassAlertConfirmation(
                              context: nestedCtx,
                              title: 'Delete?',
                              confirmLabel: 'Delete',
                              destructive: true,
                            );
                          },
                          child: const Text('Confirm'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            prompted = await showGlassTextPromptDialog(
                              context: nestedCtx,
                              title: 'Rename',
                              initialValue: 'Vol 1',
                            );
                          },
                          child: const Text('Prompt'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
      expect(find.text('Confirm'), findsOneWidget);

      await tester.tap(find.text('Prompt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(prompted, equals('Vol 1'));
      expect(find.text('Prompt'), findsOneWidget);
    },
  );

  testWidgets(
    'GlassDropZone, GlassEmptyState, and GlassIcon use labelPrimary under Cupertino dark theme',
    (tester) async {
      Color? dropIconColor;
      Color? emptyIconColor;
      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.dark),
          home: GlassTheme(
            data: const GlassThemeData(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassDropZone(
                  title: 'Drop',
                  icon: Builder(
                    builder: (ctx) {
                      dropIconColor = IconTheme.of(ctx).color;
                      return const Icon(CupertinoIcons.cloud_upload);
                    },
                  ),
                ),
                GlassEmptyState(
                  title: 'Empty',
                  emblem: Builder(
                    builder: (ctx) {
                      emptyIconColor = IconTheme.of(ctx).color;
                      return const Icon(CupertinoIcons.folder);
                    },
                  ),
                ),
                GlassIcon.sidebarLeft(),
              ],
            ),
          ),
        ),
      );

      expect(dropIconColor, equals(GlassColors.dark.labelPrimary));
      expect(dropIconColor, isNot(equals(CupertinoColors.activeBlue)));
      expect(emptyIconColor, equals(GlassColors.dark.labelPrimary));
      expect(emptyIconColor, isNot(equals(CupertinoColors.activeBlue)));
      final sidebarIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byType(GlassIcon),
          matching: find.byType(Icon),
        ),
      );
      expect(sidebarIcon.color, equals(GlassColors.dark.labelPrimary));
      expect(sidebarIcon.color, isNot(equals(CupertinoColors.activeBlue)));
    },
  );
}
