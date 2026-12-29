import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:manga_reader_kit/manga_reader_kit.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {bool dark = true}) => GlassTheme(
  data: const GlassThemeData(),
  child: MaterialApp(
    theme: dark ? ThemeData.dark() : ThemeData.light(),
    home: child,
  ),
);

void main() {
  test(
    'SpreadLayoutEngine honors Book Pose auto double-page and spine gutter',
    () {
      const book = FoldPostureGeometry(
        posture: FoldPosture.bookHalfOpened,
        hingeBounds: Rect.fromLTRB(440, 0, 456, 626),
      );
      expect(
        SpreadLayoutEngine.shouldUseDoublePage(
          layoutMode: PageLayoutMode.auto,
          direction: ReadingDirection.rtl,
          viewportWidth: 620,
          viewportHeight: 626,
          fold: book,
        ),
        isTrue,
      );
      expect(SpreadLayoutEngine.bookSpineGutterWidth(book), 16.0);
    },
  );

  test('SpreadLayoutEngine isolates forceWideSpread pages cleanly', () {
    const pages = [
      ComicPageMeta(index: 0, label: 'Cover', width: 800, height: 1200),
      ComicPageMeta(index: 1, label: 'P2', width: 800, height: 1200),
      ComicPageMeta(
        index: 2,
        label: 'P3',
        width: 800,
        height: 1200,
        forceWideSpread: true,
      ),
      ComicPageMeta(index: 3, label: 'P4', width: 800, height: 1200),
      ComicPageMeta(index: 4, label: 'P5', width: 800, height: 1200),
    ];
    final slots = SpreadLayoutEngine.buildSlots(
      pages: pages,
      doublePage: true,
      offsetFirstPage: true,
    );
    expect(slots.length, 4);
    expect(slots[0].pageIndices, [0]);
    expect(slots[1].pageIndices, [1]);
    expect(slots[2].pageIndices, [2]);
    expect(slots[2].isWideSpread, isTrue);
    expect(slots[3].pageIndices, [3, 4]);
  });

  test('SpreadLayoutEngine offsets cover, isolates wide landscape spreads, and adapts auto layout', () {
    const pages = [
      ComicPageMeta(index: 0, label: 'Cover', width: 1200, height: 1700),
      ComicPageMeta(index: 1, label: 'p2', width: 1200, height: 1700),
      ComicPageMeta(index: 2, label: 'p3', width: 1200, height: 1700),
      ComicPageMeta(index: 3, label: 'p4', width: 1200, height: 1700),
      ComicPageMeta(index: 4, label: 'Wide', width: 2400, height: 1700),
      ComicPageMeta(index: 5, label: 'p6', width: 1200, height: 1700),
      ComicPageMeta(index: 6, label: 'p7', width: 1200, height: 1700),
    ];
    final slots = SpreadLayoutEngine.buildSlots(
      pages: pages,
      doublePage: true,
      offsetFirstPage: true,
      isolateWideSpreads: true,
    );
    expect(slots.length, 5);
    expect(slots[0].pageIndices, [0]);
    expect(slots[1].pageIndices, [1, 2]);
    expect(slots[2].pageIndices, [3]);
    expect(slots[3].pageIndices, [4]);
    expect(slots[3].isWideSpread, isTrue);
    expect(slots[4].pageIndices, [5, 6]);

    expect(
      SpreadLayoutEngine.shouldUseDoublePage(
        layoutMode: PageLayoutMode.auto,
        direction: ReadingDirection.rtl,
        viewportWidth: 1180,
        viewportHeight: 820,
      ),
      isTrue,
    );
    expect(
      SpreadLayoutEngine.shouldUseDoublePage(
        layoutMode: PageLayoutMode.auto,
        direction: ReadingDirection.rtl,
        viewportWidth: 393,
        viewportHeight: 852,
      ),
      isFalse,
    );
    expect(
      SpreadLayoutEngine.shouldUseDoublePage(
        layoutMode: PageLayoutMode.auto,
        direction: ReadingDirection.vertical,
        viewportWidth: 1180,
        viewportHeight: 820,
      ),
      isFalse,
    );
  });

  testWidgets(
    'TabletopReaderDeck defaults to spoiler-free Chapters tab and switches to Pages',
    (tester) async {
      int? jumped;
      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: TabletopReaderDeck(
              chapters: const [
                ComicChapter(
                  id: 'c1',
                  title: 'Chapter 1',
                  startPageIndex: 0,
                  pageCount: 18,
                ),
              ],
              bookmarks: const [
                ComicPageBookmark(
                  id: 'b1',
                  pageIndex: 4,
                  title: 'Favorite panel',
                ),
              ],
              pageCount: 18,
              currentPage: 0,
              pageGridColumns: 6,
              onJumpToPage: (p) => jumped = p,
              pageThumbBuilder: (_, i) =>
                  ColoredBox(color: Colors.grey, child: Text('p$i')),
            ),
          ),
        ),
      );
      expect(find.text('Chapter 1'), findsOneWidget);
      await tester.tap(find.text('Bookmarks'));
      await tester.pumpAndSettle();
      expect(find.text('Favorite panel'), findsOneWidget);
      await tester.tap(find.text('Favorite panel'));
      expect(jumped, 4);
    },
  );

  testWidgets(
    'AdaptiveMangaReader renders with MemoryComicPageSource cleanly',
    (tester) async {
      final source = MemoryComicPageSource(
        title: 'Orbital Drift Vol. 1',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('Art $idx')),
      );
      await tester.pumpWidget(_wrap(AdaptiveMangaReader(source: source)));
      await tester.pumpAndSettle();
      expect(find.text('Orbital Drift Vol. 1'), findsOneWidget);
      expect(find.text('Art 0'), findsOneWidget);
    },
  );

  testWidgets('ReaderSettingsPopoverContent adapts cleanly in Light Mode', (
    tester,
  ) async {
    var dir = ReadingDirection.rtl;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 316,
              child: ReaderSettingsPopoverContent(
                direction: dir,
                layoutMode: PageLayoutMode.auto,
                pillarbox: ReaderPillarbox.off,
                separateCover: true,
                splitWidePages: false,
                backdrop: ReaderBackdrop.light,
                pageFilter: ReaderPageFilter.off,
                cropBorders: false,
                pageTurn: ReaderPageTurn.slide,
                tapZonePreset: ReaderTapZonePreset.standard,
                invertTapZones: false,
                alwaysShowPageNumber: false,
                onDirectionChanged: (v) => dir = v,
                onLayoutModeChanged: (_) {},
                onPillarboxChanged: (_) {},
                onSeparateCoverChanged: (_) {},
                onSplitWidePagesChanged: (_) {},
                onBackdropChanged: (_) {},
                onPageFilterChanged: (_) {},
                onCropBordersChanged: (_) {},
                onPageTurnChanged: (_) {},
                onTapZonePresetChanged: (_) {},
                onInvertTapZonesChanged: (_) {},
                onAlwaysShowPageNumberChanged: (_) {},
              ),
            ),
          ),
        ),
        dark: false,
      ),
    );
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text('Reading'));
    expect(Theme.of(ctx).brightness, Brightness.light);
    expect(find.text('Reading'), findsOneWidget);
    expect(find.text('Display'), findsOneWidget);
    expect(find.text('Controls'), findsOneWidget);

    // Switch to Controls tab in Light Mode to exercise TapZoneSchematicPainter
    await tester.tap(find.text('Controls'));
    await tester.pumpAndSettle();
    expect(find.text('Tap Zones'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'ReaderSettingsController updates state and round-trips JSON cleanly',
    () {
      final ctrl = ReaderSettingsController();
      addTearDown(ctrl.dispose);
      ctrl
        ..setDirection(ReadingDirection.ltr)
        ..setLayoutMode(PageLayoutMode.doublePage)
        ..setBackdrop(ReaderBackdrop.sepia)
        ..setPageFilter(ReaderPageFilter.highContrast)
        ..setAlwaysShowPageNumber(true);

      final restored = ReaderSettings.fromJson(ctrl.value.toJson());
      expect(restored, ctrl.value);
      expect(restored.direction, ReadingDirection.ltr);
      expect(restored.backdrop, ReaderBackdrop.sepia);
      ctrl.reset();
      expect(ctrl.value, const ReaderSettings());
    },
  );

  testWidgets(
    'ReaderSettingsPopoverContent.controlled drives ReaderSettingsController',
    (tester) async {
      final ctrl = ReaderSettingsController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 316,
                child: ReaderSettingsPopoverContent.controlled(
                  controller: ctrl,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('LTR'));
      await tester.pumpAndSettle();
      expect(ctrl.value.direction, ReadingDirection.ltr);
    },
  );

  testWidgets('TabletopReaderDeck supports externally controlled tabIndex', (
    tester,
  ) async {
    var activeTab = 0;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) => TabletopReaderDeck(
              tabIndex: activeTab,
              onTabChanged: (t) => setState(() => activeTab = t),
              chapters: const [
                ComicChapter(
                  id: 'c1',
                  title: 'Ch. 1',
                  startPageIndex: 0,
                  pageCount: 12,
                ),
              ],
              bookmarks: const [
                ComicPageBookmark(id: 'b1', pageIndex: 2, title: 'Saved Panel'),
              ],
              pageCount: 12,
              currentPage: 0,
              onJumpToPage: (_) {},
              pageThumbBuilder: (_, i) => Text('p$i'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Ch. 1'), findsOneWidget);
    await tester.tap(find.text('Bookmarks'));
    await tester.pumpAndSettle();
    expect(activeTab, 1);
    expect(find.text('Saved Panel'), findsOneWidget);
  });

  testWidgets('AdaptiveMangaReader mounts bottomRightOverlayBuilder cleanly', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AdaptiveMangaReader(
          source: MemoryComicPageSource(
            title: 'Test Manga',
            pages: const [
              ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
              ComicPageMeta(index: 1, label: '2', width: 800, height: 1200),
            ],
            pageWidgetBuilder: (_, idx) => Center(child: Text('Art $idx')),
          ),
          bottomRightOverlayBuilder: (_, _) => VisionActionControl(
            onToggleLasso: () => tapped = true,
            onToggleLiveText: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Subject Lift'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Subject Lift'));
    expect(tapped, isTrue);
  });

  testWidgets(
    'AdaptiveMangaReader wires tap zones, vertical mode, splitHalf, and alwaysShowPageNumber',
    (tester) async {
      final ctrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.rtl,
          layoutMode: PageLayoutMode.singlePage,
          pageTurn: ReaderPageTurn.instant,
          alwaysShowPageNumber: true,
        ),
      );
      addTearDown(ctrl.dispose);

      final source = MemoryComicPageSource(
        title: 'Wired Reader',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 2400, height: 1200),
          ComicPageMeta(index: 2, label: '3', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('PageArt $idx')),
      );

      int? reportedPage;
      await tester.pumpWidget(
        _wrap(
          AdaptiveMangaReader(
            source: source,
            settingsController: ctrl,
            onPageChanged: (p) => reportedPage = p,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PageArt 0'), findsOneWidget);

      // Tap center toggles HUD off, leaving alwaysShowPageNumber visible
      await tester.tapAt(const Offset(400, 300));
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);

      // RTL standard tap zone: left edge advances to next page
      await tester.tapAt(const Offset(50, 300));
      await tester.pumpAndSettle();
      expect(reportedPage, 1);
      expect(find.text('PageArt 1'), findsOneWidget);

      // Switch to vertical webtoon mode -> renders ListView + vertical rail
      ctrl.setDirection(ReadingDirection.vertical);
      await tester.pumpAndSettle();
      expect(find.byType(ListView), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdaptiveMangaReader splitWidePages steps cleanly forward and back across both halves',
    (tester) async {
      final ctrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.ltr,
          layoutMode: PageLayoutMode.singlePage,
          splitWidePages: true,
          pageTurn: ReaderPageTurn.instant,
          alwaysShowPageNumber: true,
        ),
      );
      addTearDown(ctrl.dispose);

      final source = MemoryComicPageSource(
        title: 'Split Test',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 2400, height: 1200),
          ComicPageMeta(index: 2, label: '3', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('SplitArt $idx')),
      );

      await tester.pumpWidget(
        _wrap(AdaptiveMangaReader(source: source, settingsController: ctrl)),
      );
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 0'), findsOneWidget);

      // Hide HUD first so tap zones are active.
      await tester.tapAt(const Offset(400, 300));
      await tester.pumpAndSettle();

      AlignmentGeometry currentSplitAlignment() => tester
          .widget<Align>(
            find.ancestor(
              of: find.text('SplitArt 1'),
              matching: find.byWidgetPredicate(
                (w) => w is Align && w.widthFactor == 0.5,
              ),
            ),
          )
          .alignment;

      // Forward: 0 -> 1 (left half) -> 1 (right half) -> 2
      await tester.tapAt(const Offset(760, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 1'), findsOneWidget);
      expect(currentSplitAlignment(), Alignment.centerLeft);

      await tester.tapAt(const Offset(760, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 1'), findsOneWidget);
      expect(currentSplitAlignment(), Alignment.centerRight);

      await tester.tapAt(const Offset(760, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 2'), findsOneWidget);

      // Back: 2 -> 1 (right half) -> 1 (left half) -> 0
      await tester.tapAt(const Offset(40, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 1'), findsOneWidget);
      expect(currentSplitAlignment(), Alignment.centerRight);
      await tester.tapAt(const Offset(40, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 1'), findsOneWidget);
      expect(currentSplitAlignment(), Alignment.centerLeft);
      await tester.tapAt(const Offset(40, 300));
      await tester.pumpAndSettle();
      expect(find.text('SplitArt 0'), findsOneWidget);
    },
  );

  testWidgets(
    'AdaptiveMangaReader loads bytesLoader once and caches across HUD toggles',
    (tester) async {
      final png = Uint8List.fromList(const [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0A,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x00,
        0x01,
        0x00,
        0x00,
        0x05,
        0x00,
        0x01,
        0x0D,
        0x0A,
        0x2D,
        0xB4,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);
      final calls = <int>[];
      final source = MemoryComicPageSource(
        title: 'Bytes Manga',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
        ],
        bytesLoader: (idx) async {
          calls.add(idx);
          return png;
        },
      );

      await tester.pumpWidget(_wrap(AdaptiveMangaReader(source: source)));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsWidgets);
      final initialCalls = calls.where((i) => i == 0).length;
      expect(initialCalls, greaterThanOrEqualTo(1));

      // Toggle HUD twice and verify page 0 bytes are not re-fetched on rebuild.
      await tester.tapAt(const Offset(400, 300));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(400, 300));
      await tester.pumpAndSettle();
      expect(calls.where((i) => i == 0).length, equals(initialCalls));
    },
  );

  testWidgets(
    'Book-leaf scrubbers scope hits, survive narrow tracks, and respect reduceTransparency',
    (tester) async {
      var behindTaps = 0;
      const slots = [
        LiquidGlassBookLeafSlot(primaryIndex: 0),
        LiquidGlassBookLeafSlot(primaryIndex: 1),
      ];
      await tester.pumpWidget(
        _wrap(
          Stack(
            children: [
              Positioned(
                top: 16,
                left: 16,
                child: ElevatedButton(
                  onPressed: () => behindTaps++,
                  child: const Text('Behind'),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: LiquidGlassBookLeafScrubber(
                  totalPages: 2,
                  slots: slots,
                  activeSlotIndex: 0,
                  pagePreviewBuilder: (_, _) => const SizedBox.expand(),
                  onSlotChanged: (_) {},
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Behind'));
      expect(behindTaps, 1);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 0,
            height: 0,
            child: LiquidGlassBookLeafScrubber(
              totalPages: 2,
              slots: slots,
              activeSlotIndex: 0,
              pagePreviewBuilder: (_, _) => const SizedBox.expand(),
              onSlotChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(reduceTransparency: true),
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    width: 240,
                    child: LiquidGlassBookLeafScrubber(
                      totalPages: 2,
                      slots: slots,
                      activeSlotIndex: 0,
                      pagePreviewBuilder: (_, _) => const SizedBox.expand(),
                      onSlotChanged: (_) {},
                    ),
                  ),
                  SizedBox(
                    height: 240,
                    child: LiquidGlassVerticalBookLeafRail(
                      totalPages: 2,
                      currentIndex: 0,
                      pagePreviewBuilder: (_, _) => const SizedBox.expand(),
                      onPageChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(LiquidGlass), findsNothing);
    },
  );

  testWidgets('MangaPageContextMenuHost delegates to GlassContextMenu', (
    tester,
  ) async {
    var exported = false;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: Center(
            child: MangaPageContextMenuHost(
              pageIndex: 0,
              isDoublePageMode: false,
              isBookmarked: false,
              isWideSpread: false,
              onExportPage: () => exported = true,
              child: const SizedBox(
                width: 120,
                height: 160,
                child: Center(child: Text('Leaf Page')),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(GlassContextMenu), findsOneWidget);
    await tester.longPress(find.text('Leaf Page'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export Page'));
    await tester.pumpAndSettle();
    expect(exported, isTrue);
  });

  testWidgets(
    'TabletopReaderDeck renders chapter rows in GlassContainer with legible dark-mode page count',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: TabletopReaderDeck(
              chapters: const [
                ComicChapter(
                  id: 'c1',
                  title: 'Chapter One',
                  startPageIndex: 0,
                  pageCount: 12,
                ),
              ],
              bookmarks: const [],
              pageCount: 12,
              currentPage: 0,
              onJumpToPage: (_) {},
              pageThumbBuilder: (_, i) => Text('p$i'),
            ),
          ),
          dark: true,
        ),
      );
      await tester.pump();
      expect(
        find.ancestor(
          of: find.text('Chapter One'),
          matching: find.byType(GlassContainer),
        ),
        findsOneWidget,
      );
      final pageCountText = tester.widget<Text>(find.text('12p'));
      expect(pageCountText.style?.color, equals(GlassColors.dark.labelPrimary));
      expect(
        pageCountText.style?.color,
        isNot(equals(GlassColors.dark.accent)),
      );
    },
  );

  testWidgets(
    'ReaderSettingsPopoverContent wraps itself in a Liquid Glass popover platter standalone with zero AnimatedOpacity, and skips nesting inside solid hosts',
    (tester) async {
      final ctrl = ReaderSettingsController();
      addTearDown(ctrl.dispose);

      for (final isDark in [true, false]) {
        await tester.pumpWidget(
          _wrap(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 316,
                  child: ReaderSettingsPopoverContent.controlled(
                    controller: ctrl,
                  ),
                ),
              ),
            ),
            dark: isDark,
          ),
        );
        await tester.pumpAndSettle();

        final hostGlass = find.ancestor(
          of: find.text('Direction'),
          matching: find.byType(GlassContainer),
        );
        expect(hostGlass, findsOneWidget);
        final container = tester.widget<GlassContainer>(hostGlass);
        expect(container.role, equals(GlassSurfaceRole.popover));
        expect(container.useOwnLayer, isTrue);

        final innerStyle = tester.widget<InheritedGlassSurfaceStyle>(
          find
              .descendant(
                of: hostGlass,
                matching: find.byType(InheritedGlassSurfaceStyle),
              )
              .first,
        );
        expect(innerStyle.surfaceStyle, equals(GlassSurfaceStyle.solid));

        expect(
          find.descendant(
            of: find.byType(ReaderSettingsPopoverContent),
            matching: find.byType(AnimatedOpacity),
          ),
          findsNothing,
        );
      }

      // Inside an existing solid popover host, do not nest a redundant GlassContainer.
      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 316,
                child: InheritedGlassSurfaceStyle(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  child: ReaderSettingsPopoverContent.controlled(
                    controller: ctrl,
                  ),
                ),
              ),
            ),
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ReaderSettingsPopoverContent),
          matching: find.byType(GlassContainer),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'AdaptiveMangaReader uses finger-tracking PageView for slide mode and locks physics when zoomed',
    (tester) async {
      final settingsCtrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.rtl,
          layoutMode: PageLayoutMode.singlePage,
          pageTurn: ReaderPageTurn.slide,
        ),
      );
      final zoomCtrl = ZoomableMediaViewportController();
      addTearDown(settingsCtrl.dispose);
      addTearDown(zoomCtrl.dispose);

      final interactionStates = <bool>[];
      final source = MemoryComicPageSource(
        title: 'Swipe Manga',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 800, height: 1200),
          ComicPageMeta(index: 2, label: '3', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('Swipe $idx')),
      );

      await tester.pumpWidget(
        _wrap(
          AdaptiveMangaReader(
            source: source,
            settingsController: settingsCtrl,
            zoomController: zoomCtrl,
            onPageInteractionActiveChanged: interactionStates.add,
          ),
        ),
      );
      await tester.pumpAndSettle();

      var pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.reverse, isTrue);
      expect(pageView.physics, isA<BouncingScrollPhysics>());

      // RTL: drag right advances to next page.
      await tester.drag(find.text('Swipe 0'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Swipe 1'), findsOneWidget);

      // Zoom in -> PageView physics lock & interaction callback reports active.
      zoomCtrl.zoomIn();
      await tester.pumpAndSettle();
      pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.physics, isA<NeverScrollableScrollPhysics>());
      expect(interactionStates, contains(true));

      // Reset zoom -> unlocks PageView physics & interaction settles false.
      zoomCtrl.resetZoom();
      await tester.pumpAndSettle();
      pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.physics, isA<BouncingScrollPhysics>());
      expect(interactionStates.last, isFalse);

      // LTR reverses PageView direction cleanly.
      settingsCtrl.setDirection(ReadingDirection.ltr);
      await tester.pumpAndSettle();
      pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.reverse, isFalse);
    },
  );

  testWidgets(
    'AdaptiveMangaReader fade mode transitions directionally and ignores errors',
    (tester) async {
      final settingsCtrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.ltr,
          layoutMode: PageLayoutMode.singlePage,
          pageTurn: ReaderPageTurn.fade,
        ),
      );
      addTearDown(settingsCtrl.dispose);

      final source = MemoryComicPageSource(
        title: 'Fade Comic',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('Fade $idx')),
      );

      await tester.pumpWidget(
        _wrap(
          AdaptiveMangaReader(source: source, settingsController: settingsCtrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fade 0'), findsOneWidget);
      expect(find.byType(AnimatedSwitcher), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.text('Fade 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.text('Fade 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ComicPageSource dynamic pageDimensionsListenable updates spreads and buildThumbnailWidget is used',
    (tester) async {
      final dims = ValueNotifier<Map<int, Size>>(const {});
      addTearDown(dims.dispose);
      final settingsCtrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.ltr,
          layoutMode: PageLayoutMode.doublePage,
          separateCover: true,
          pageTurn: ReaderPageTurn.instant,
        ),
      );
      addTearDown(settingsCtrl.dispose);

      final thumbCalls = <int>[];
      final source = MemoryComicPageSource(
        title: 'Dynamic CBZ',
        pageDimensionsListenable: dims,
        pages: const [
          ComicPageMeta(index: 0, label: 'Cover'),
          ComicPageMeta(index: 1, label: 'P2'),
          ComicPageMeta(index: 2, label: 'P3'),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('Full $idx')),
        thumbnailWidgetBuilder: (_, idx) {
          thumbCalls.add(idx);
          return Center(child: Text('Thumb $idx'));
        },
      );

      await tester.pumpWidget(
        _wrap(
          AdaptiveMangaReader(
            source: source,
            settingsController: settingsCtrl,
            postureOverride: const FoldPostureGeometry(
              posture: FoldPosture.tabletop,
              hingeBounds: Rect.fromLTWH(0, 300, 800, 16),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch TabletopReaderDeck to Pages tab to verify thumbnail builder.
      await tester.tap(find.text('Pages'));
      await tester.pumpAndSettle();
      expect(thumbCalls, isNotEmpty);
      expect(find.text('Thumb 0'), findsWidgets);

      // Jump to page 1 (initially paired with page 2 in double-page mode).
      await tester.tap(find.text('Thumb 1'));
      await tester.pumpAndSettle();
      expect(find.text('Full 1'), findsOneWidget);
      expect(find.text('Full 2'), findsOneWidget);

      // Dynamically sniff page 1 as a wide landscape spread -> isolates page 1.
      dims.value = const {1: Size(2400, 1200)};
      await tester.pumpAndSettle();
      expect(find.text('Full 1'), findsOneWidget);
      expect(find.text('Full 2'), findsNothing);
    },
  );

  testWidgets(
    'AdaptiveMangaReader keyboard shortcuts handle RTL/LTR arrows, Space/PageUp/Down, Home/End, B, D, +/-/0, and Escape',
    (tester) async {
      final settingsCtrl = ReaderSettingsController(
        const ReaderSettings(
          direction: ReadingDirection.rtl,
          layoutMode: PageLayoutMode.singlePage,
          pageTurn: ReaderPageTurn.instant,
        ),
      );
      final zoomCtrl = ZoomableMediaViewportController();
      addTearDown(settingsCtrl.dispose);
      addTearDown(zoomCtrl.dispose);

      final bookmarkedPages = <int>[];
      var closed = false;
      final source = MemoryComicPageSource(
        title: 'Keyboard Reader',
        pages: const [
          ComicPageMeta(index: 0, label: '1', width: 800, height: 1200),
          ComicPageMeta(index: 1, label: '2', width: 800, height: 1200),
          ComicPageMeta(index: 2, label: '3', width: 800, height: 1200),
          ComicPageMeta(index: 3, label: '4', width: 800, height: 1200),
        ],
        pageWidgetBuilder: (_, idx) => Center(child: Text('KeyPage $idx')),
      );

      await tester.pumpWidget(
        _wrap(
          AdaptiveMangaReader(
            source: source,
            settingsController: settingsCtrl,
            zoomController: zoomCtrl,
            onToggleBookmark: bookmarkedPages.add,
            onClose: () => closed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 0'), findsOneWidget);

      // RTL ArrowLeft advances; ArrowRight goes back.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 0'), findsOneWidget);

      // Space, PageDown, PageUp, End, Home.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 2'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 3'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(find.text('KeyPage 0'), findsOneWidget);

      // B toggles bookmark; D toggles layout mode.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.pumpAndSettle();
      expect(bookmarkedPages, [0]);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pumpAndSettle();
      expect(settingsCtrl.value.layoutMode, PageLayoutMode.doublePage);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pumpAndSettle();
      expect(settingsCtrl.value.layoutMode, PageLayoutMode.singlePage);

      // Zoom shortcuts: +, -, 0.
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isTrue);
      expect(zoomCtrl.scale, closeTo(1.5, 0.01));

      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isFalse);

      // Escape resets zoom first, then invokes onClose.
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(zoomCtrl.isZoomed, isFalse);
      expect(closed, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(closed, isTrue);
    },
  );

  testWidgets(
    'PageContextAction defaults sfSymbol to null and MangaPageContextMenuHost populates SF Symbol hints',
    (tester) async {
      final defaultAction = PageContextAction(
        label: 'Custom',
        onSelected: () {},
      );
      expect(defaultAction.sfSymbol, isNull);

      final customAction = PageContextAction(
        label: 'Inspect',
        sfSymbol: 'star',
        onSelected: () {},
      );
      expect(customAction.sfSymbol, 'star');

      var captured = <PageContextAction>[];
      Widget buildHost({
        required bool isBookmarked,
        required bool isWideSpread,
      }) => _wrap(
        Scaffold(
          body: MangaPageContextMenuHost(
            pageIndex: 0,
            isDoublePageMode: true,
            isBookmarked: isBookmarked,
            isWideSpread: isWideSpread,
            onToggleBookmark: () {},
            onToggleWideSpread: () {},
            onExportPage: () {},
            extraActions: [
              PageContextAction(
                label: 'Inspect',
                sfSymbol: 'sparkles',
                onSelected: () {},
              ),
            ],
            nativeBuilder: (_, _, actions, child) {
              captured = actions;
              return child;
            },
            child: const Text('Page'),
          ),
        ),
      );

      await tester.pumpWidget(
        buildHost(isBookmarked: false, isWideSpread: false),
      );
      expect(
        captured.map((a) => a.sfSymbol).toList(),
        equals(['bookmark', 'book.pages', 'square.and.arrow.up', 'sparkles']),
      );

      await tester.pumpWidget(
        buildHost(isBookmarked: true, isWideSpread: true),
      );
      expect(
        captured.map((a) => a.sfSymbol).toList(),
        equals([
          'bookmark.slash',
          'book.pages',
          'square.and.arrow.up',
          'sparkles',
        ]),
      );
    },
  );
}
