import 'package:material_ui/material_ui.dart';
import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

@book.UseCase(name: 'Split view', type: HingeSplitDeckLayout, path: 'Adaptive')
Widget split(BuildContext context) => const HingeSplitDeckLayout(
  primaryPane: Center(child: Text('Canvas')),
  secondaryDeck: Center(child: Text('Inspector')),
);
@book.UseCase(name: 'Centered', type: FoldSafeCenter, path: 'Adaptive')
Widget safe(BuildContext context) =>
    const FoldSafeCenter(child: Text('Reading pane'));
@book.UseCase(name: 'Dark', type: StudioGraphiteBackdrop, path: 'Adaptive')
Widget dark(BuildContext context) => const StudioGraphiteBackdrop();
@book.UseCase(name: 'Light', type: StudioAlabasterBackdrop, path: 'Adaptive')
Widget light(BuildContext context) => const StudioAlabasterBackdrop();
@book.UseCase(name: 'Automatic', type: StudioAdaptiveBackdrop, path: 'Adaptive')
Widget automatic(BuildContext context) => const StudioAdaptiveBackdrop();
@book.UseCase(name: 'Files', type: GlassDropZone, path: 'Adaptive')
Widget drop(BuildContext context) => const GlassDropZone(
  icon: Icon(Icons.upload_file),
  title: 'Drop files here',
);
@book.UseCase(name: 'Library', type: GlassEmptyState, path: 'Adaptive')
Widget empty(BuildContext context) =>
    const GlassEmptyState(emblem: Icon(Icons.folder_open), title: 'No books');
@book.UseCase(name: 'Import', type: GlassFloatingProgressPill, path: 'Adaptive')
Widget progress(BuildContext context) => const GlassFloatingProgressPill(
  visible: true,
  label: 'Importing',
  progress: .6,
);
@book.UseCase(name: 'Library', type: GlassTitlePill, path: 'Adaptive')
Widget title(BuildContext context) => GlassTitlePill(
  title: 'Library',
  popoverBuilder: (_, close) =>
      TextButton(onPressed: close, child: const Text('Close')),
);
@book.UseCase(name: 'Tools', type: VisionActionControl, path: 'Adaptive')
Widget vision(BuildContext context) =>
    VisionActionControl(onToggleLasso: () {}, onToggleLiveText: () {});
@book.UseCase(name: 'Sidebar', type: GlassIcon, path: 'Adaptive')
Widget glyph(BuildContext context) => GlassIcon.sidebarLeft();
@book.UseCase(name: 'Folder', type: FannedFolderCard, path: 'Adaptive')
Widget folder(BuildContext context) => const SizedBox(
  width: 160,
  height: 200,
  child: FannedFolderCard(title: 'Travel', itemCount: 8),
);
@book.UseCase(name: 'Selected', type: GlassSelectionHalo, path: 'Adaptive')
Widget halo(BuildContext context) => GlassSelectionHalo(
  selected: true,
  selectionMode: true,
  child: folder(context),
);
@book.UseCase(name: 'Shelves', type: MinimalistMasonryGrid, path: 'Adaptive')
Widget shelves(BuildContext context, {int columns = 3}) =>
    MinimalistMasonryGrid(
      columns: columns,
      itemCount: 12,
      itemAspectRatio: (i) => i.isEven ? 0.8 : 1,
      itemBuilder: (_, i) => ColoredBox(
        color: Colors.primaries[i],
        child: Center(child: Text('Vol. ${i + 1}')),
      ),
    );
@book.UseCase(name: 'Pinch', type: GlassPinchColumnZoom, path: 'Adaptive')
Widget pinch(BuildContext context) => const _PinchFixture();

class _PinchFixture extends StatefulWidget {
  const _PinchFixture();

  @override
  State<_PinchFixture> createState() => _PinchFixtureState();
}

class _PinchFixtureState extends State<_PinchFixture> {
  var columns = 3;

  @override
  Widget build(BuildContext context) => GlassPinchColumnZoom(
    columns: columns,
    minColumns: 1,
    maxColumns: 5,
    onColumnsChanged: (next) => setState(() => columns = next),
    child: shelves(context, columns: columns),
  );
}

@book.UseCase(name: 'Viewport', type: ZoomableMediaViewport, path: 'Adaptive')
Widget viewport(BuildContext context) => const _ViewportFixture();

class _ViewportFixture extends StatefulWidget {
  const _ViewportFixture();

  @override
  State<_ViewportFixture> createState() => _ViewportFixtureState();
}

class _ViewportFixtureState extends State<_ViewportFixture> {
  final controller = ZoomableMediaViewportController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 320,
    height: 360,
    child: ZoomableMediaViewport(
      controller: controller,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.indigo, Colors.teal],
          ),
        ),
        child: Center(child: Text('Double-tap or pinch')),
      ),
    ),
  );
}
