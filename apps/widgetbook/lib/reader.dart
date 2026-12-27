import 'package:material_ui/material_ui.dart';
import 'package:manga_reader_kit/manga_reader_kit.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

const _count = 12;
const _marks = [ComicPageBookmark(id: 'start', pageIndex: 1, title: 'Harbor')];
const _chapters = [
  ComicChapter(
    id: 'chapter',
    title: 'The crossing',
    startPageIndex: 0,
    pageCount: _count,
  ),
];
Widget _page(BuildContext context, int index) => ColoredBox(
  color: Colors.primaries[index % Colors.primaries.length].shade200,
  child: Center(child: Text('${index + 1}')),
);

@book.UseCase(
  name: 'In memory',
  type: AdaptiveMangaReader,
  path: 'Reader',
  cloudExclude: true,
)
Widget reader(BuildContext context) => AdaptiveMangaReader(
  source: MemoryComicPageSource(
    title: 'The crossing',
    chapters: _chapters,
    pages: List.generate(
      _count,
      (i) => ComicPageMeta(index: i, label: 'Page ${i + 1}'),
    ),
    pageWidgetBuilder: _page,
  ),
);
@book.UseCase(
  name: 'Horizontal',
  type: LiquidGlassBookLeafScrubber,
  path: 'Reader',
)
Widget scrub(BuildContext context) => const _HorizontalScrubberFixture();

class _HorizontalScrubberFixture extends StatefulWidget {
  const _HorizontalScrubberFixture();

  @override
  State<_HorizontalScrubberFixture> createState() =>
      _HorizontalScrubberFixtureState();
}

class _HorizontalScrubberFixtureState
    extends State<_HorizontalScrubberFixture> {
  var index = 2;
  final slots = List.generate(
    _count,
    (i) => LiquidGlassBookLeafSlot(primaryIndex: i),
  );

  @override
  Widget build(BuildContext context) => LiquidGlassBookLeafScrubber(
    totalPages: _count,
    slots: slots,
    activeSlotIndex: index,
    pagePreviewBuilder: _page,
    onSlotChanged: (i) => setState(() => index = i),
  );
}

@book.UseCase(
  name: 'Vertical',
  type: LiquidGlassVerticalBookLeafRail,
  path: 'Reader',
)
Widget rail(BuildContext context) => const _VerticalRailFixture();

class _VerticalRailFixture extends StatefulWidget {
  const _VerticalRailFixture();

  @override
  State<_VerticalRailFixture> createState() => _VerticalRailFixtureState();
}

class _VerticalRailFixtureState extends State<_VerticalRailFixture> {
  var index = 2;

  @override
  Widget build(BuildContext context) => LiquidGlassVerticalBookLeafRail(
    totalPages: _count,
    currentIndex: index,
    pagePreviewBuilder: _page,
    onPageChanged: (i) => setState(() => index = i),
  );
}

@book.UseCase(
  name: 'Page actions',
  type: MangaPageContextMenuHost,
  path: 'Reader',
  cloudExclude: true,
)
Widget pageMenu(BuildContext context) => MangaPageContextMenuHost(
  pageIndex: 1,
  isDoublePageMode: false,
  isBookmarked: true,
  isWideSpread: false,
  child: _page(context, 1),
);
@book.UseCase(name: 'Bookmark', type: ReaderTitlePill, path: 'Reader')
Widget title(BuildContext context) => ReaderTitlePill(
  title: 'The crossing',
  currentPage: 1,
  totalPages: _count,
  isCurrentPageBookmarked: true,
  bookmarks: _marks,
  onToggleBookmarkCurrentPage: () {},
  onJumpToPage: (_) {},
);
@book.UseCase(name: 'Chapters', type: TabletopReaderDeck, path: 'Reader')
Widget deck(BuildContext context) => TabletopReaderDeck(
  chapters: _chapters,
  bookmarks: _marks,
  pageCount: _count,
  currentPage: 1,
  pageThumbBuilder: _page,
  onJumpToPage: (_) {},
);
@book.UseCase(name: 'Annotation', type: PageOverlaySlot, path: 'Reader')
Widget annotation(BuildContext context) => PageOverlaySlot(
  pageIndex: 1,
  page: _page(context, 1),
  overlayBuilder: (_, i) =>
      const Align(alignment: Alignment.topRight, child: Icon(Icons.bookmark)),
);
@book.UseCase(
  name: 'Preferences',
  type: ReaderSettingsPopoverContent,
  path: 'Reader',
)
Widget settings(BuildContext context) => const _Settings();

class _Settings extends StatefulWidget {
  const _Settings();
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final controller = ReaderSettingsController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 316,
    child: ReaderSettingsPopoverContent.controlled(controller: controller),
  );
}
