import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';

import '../components/pinch_column_zoom.dart';

/// Pure-Flutter **viewport-virtualized** Minimalist Masonry Grid backed by
/// [SliverMasonryGrid] with an optional scroll-along [header] widget and
/// two-finger pinch-to-zoom column density (`minColumns..maxColumns`).
class MinimalistMasonryGrid extends StatefulWidget {
  const MinimalistMasonryGrid({
    super.key,
    required this.itemCount,
    required this.itemAspectRatio,
    required this.itemBuilder,
    this.columns = 4,
    this.minColumns = 2,
    this.maxColumns = 8,
    this.onColumnsChanged,
    this.spacing = 12,
    this.cacheExtent = 320,
    this.padding = EdgeInsets.zero,
    this.controller,
    this.physics,
    this.header,
    this.headerSpacing = 14,
  });

  final int itemCount;
  final double Function(int index) itemAspectRatio;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final int columns;
  final int minColumns;
  final int maxColumns;
  final ValueChanged<int>? onColumnsChanged;
  final double spacing;
  final double cacheExtent;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final Widget? header;
  final double headerSpacing;

  @override
  State<MinimalistMasonryGrid> createState() => _MinimalistMasonryGridState();
}

class _MinimalistMasonryGridState extends State<MinimalistMasonryGrid> {
  ScrollController? _internalController;

  ScrollController get _controller =>
      widget.controller ?? (_internalController ??= ScrollController());

  @override
  void didUpdateWidget(covariant MinimalistMasonryGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == null && widget.controller != null) {
      _internalController?.dispose();
      _internalController = null;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cols = widget.columns.clamp(widget.minColumns, widget.maxColumns);
    final resolvedPadding = widget.padding.resolve(Directionality.of(context));

    final grid = CustomScrollView(
      controller: _controller,
      physics: widget.physics ?? const BouncingScrollPhysics(),
      scrollCacheExtent: ScrollCacheExtent.pixels(widget.cacheExtent),
      slivers: [
        if (widget.header != null) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              resolvedPadding.left,
              resolvedPadding.top,
              resolvedPadding.right,
              widget.itemCount > 0
                  ? widget.headerSpacing
                  : resolvedPadding.bottom,
            ),
            sliver: SliverToBoxAdapter(child: widget.header!),
          ),
        ],
        if (widget.itemCount > 0)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              resolvedPadding.left,
              widget.header != null ? 0.0 : resolvedPadding.top,
              resolvedPadding.right,
              resolvedPadding.bottom,
            ),
            sliver: SliverMasonryGrid.count(
              crossAxisCount: cols,
              mainAxisSpacing: widget.spacing,
              crossAxisSpacing: widget.spacing,
              childCount: widget.itemCount,
              itemBuilder: (context, index) => AspectRatio(
                aspectRatio: widget.itemAspectRatio(index).clamp(0.35, 3.0),
                child: widget.itemBuilder(context, index),
              ),
            ),
          ),
      ],
    );

    return GlassPinchColumnZoom(
      columns: cols,
      minColumns: widget.minColumns,
      maxColumns: widget.maxColumns,
      onColumnsChanged: widget.onColumnsChanged,
      child: grid,
    );
  }
}
