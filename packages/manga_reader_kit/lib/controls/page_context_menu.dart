import 'package:adaptive_fold_kit/adaptive_fold_kit.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

/// Action presented when tapping and holding a single manga page.
@immutable
class PageContextAction {
  const PageContextAction({
    required this.label,
    required this.onSelected,
    this.icon,
    this.sfSymbol,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onSelected;
  final Widget? icon;

  /// Optional SF Symbol name for native iOS `UIContextMenuInteraction` bridges.
  final String? sfSymbol;
  final bool destructive;
}

/// Optional native context-menu plug-in builder.
typedef PageContextMenuBuilder = Widget Function(
  BuildContext context,
  int pageIndex,
  List<PageContextAction> actions,
  Widget child,
);

/// Wraps a single manga page so tapping and holding lifts ONLY that page —
/// never the whole double spread — and surfaces page actions via
/// [GlassContextMenu] (or a native `UIContextMenuInteraction` builder).
class MangaPageContextMenuHost extends StatelessWidget {
  const MangaPageContextMenuHost({
    super.key,
    required this.pageIndex,
    required this.isDoublePageMode,
    required this.isBookmarked,
    required this.isWideSpread,
    required this.child,
    this.onToggleBookmark,
    this.onToggleWideSpread,
    this.onExportPage,
    this.extraActions = const [],
    this.nativeBuilder,
  });

  final int pageIndex;
  final bool isDoublePageMode;
  final bool isBookmarked;
  final bool isWideSpread;
  final Widget child;
  final VoidCallback? onToggleBookmark;
  final VoidCallback? onToggleWideSpread;
  final VoidCallback? onExportPage;
  final List<PageContextAction> extraActions;
  final PageContextMenuBuilder? nativeBuilder;

  List<PageContextAction> _buildActions(Color fg) {
    return [
      if (onToggleBookmark != null)
        PageContextAction(
          label: isBookmarked ? 'Remove Bookmark' : 'Bookmark Page',
          icon: GlassIcon.bookmark(size: 16, filled: isBookmarked, color: fg),
          sfSymbol: isBookmarked ? 'bookmark.slash' : 'bookmark',
          onSelected: onToggleBookmark!,
        ),
      if (isDoublePageMode && onToggleWideSpread != null)
        PageContextAction(
          label: isWideSpread ? 'Unset Wide Spread' : 'Set as Wide Spread',
          icon: GlassIcon.doublePage(size: 16, color: fg),
          sfSymbol: 'book.pages',
          onSelected: onToggleWideSpread!,
        ),
      if (onExportPage != null)
        PageContextAction(
          label: 'Export Page',
          icon: GlassIcon.share(size: 16, color: fg),
          sfSymbol: 'square.and.arrow.up',
          onSelected: onExportPage!,
        ),
      ...extraActions,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final fg = GlassTheme.colorsOf(context).labelPrimary;
    final actions = _buildActions(fg);
    if (actions.isEmpty) return child;

    if (nativeBuilder != null) {
      return nativeBuilder!(context, pageIndex, actions, child);
    }

    return GlassContextMenu(
      actions: [
        for (final a in actions)
          GlassContextMenuAction(
            icon: a.icon,
            isDestructive: a.destructive,
            onPressed: a.onSelected,
            child: Text(a.label),
          ),
      ],
      child: child,
    );
  }
}
