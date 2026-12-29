import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';

import '../surfaces/glass_vibrant_tint.dart';
import '../theme/glass_theme.dart';

/// Registration record for press-and-drag selection inside `GlassMenu`.
class GlassMenuItemEntry {
  const GlassMenuItemEntry({
    required this.token,
    required this.context,
    required this.isInteractive,
    required this.activate,
  });

  final Object token;
  final BuildContext context;
  final bool Function() isInteractive;
  final VoidCallback activate;
}

/// Inherited hook allowing [GlassMenuItem] to dismiss its enclosing `GlassMenu`
/// automatically on tap, register for press-and-drag selection, and align
/// leading checkmark/icon columns cleanly, while also functioning standalone
/// inside popovers.
class GlassMenuScope extends InheritedWidget {
  const GlassMenuScope({
    super.key,
    required this.onItemActivated,
    required this.hasSelectionColumn,
    required this.hasIconColumn,
    required this.highlightedItemToken,
    required this.registerItem,
    required this.unregisterItem,
    required super.child,
  });

  final VoidCallback onItemActivated;
  final bool hasSelectionColumn;
  final bool hasIconColumn;
  final ValueListenable<Object?> highlightedItemToken;
  final void Function(GlassMenuItemEntry entry) registerItem;
  final void Function(Object token) unregisterItem;

  static GlassMenuScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GlassMenuScope>();
  }

  @override
  bool updateShouldNotify(GlassMenuScope oldWidget) =>
      onItemActivated != oldWidget.onItemActivated ||
      hasSelectionColumn != oldWidget.hasSelectionColumn ||
      hasIconColumn != oldWidget.hasIconColumn ||
      highlightedItemToken != oldWidget.highlightedItemToken ||
      registerItem != oldWidget.registerItem ||
      unregisterItem != oldWidget.unregisterItem;
}

/// Shared hover/press/destructive interactive row used by [GlassMenuItem],
/// confirmation dialogs, and context menus.
class GlassActionRow extends StatefulWidget {
  const GlassActionRow({
    super.key,
    required this.child,
    this.leading,
    this.trailing,
    this.isDestructive = false,
    this.enabled = true,
    this.isHighlighted = false,
    this.minHeight = 42,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.onTap,
  });

  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final bool isDestructive;
  final bool enabled;
  final bool isHighlighted;
  final double minHeight;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  State<GlassActionRow> createState() => _GlassActionRowState();
}

class _GlassActionRowState extends State<GlassActionRow> {
  static const Color _transparent = Color(0x00000000);
  bool _hovered = false;
  bool _pressed = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final colors = GlassTheme.colorsOf(context);
    final baseFg = widget.isDestructive
        ? colors.destructive
        : colors.labelPrimary;
    final fg = widget.enabled ? baseFg : baseFg.withValues(alpha: 0.42);
    final bg = ((_pressed || widget.isHighlighted) && _interactive)
        ? (isDark ? const Color(0x26FFFFFF) : const Color(0x16000000))
        : (_hovered && _interactive)
        ? (isDark ? const Color(0x16FFFFFF) : const Color(0x0D000000))
        : _transparent;

    return MouseRegion(
      cursor: _interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) {
        if (_interactive) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _interactive ? widget.onTap : null,
        onTapDown: _interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _interactive
            ? () => setState(() => _pressed = false)
            : null,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 90),
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: widget.padding,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(widget.borderRadius),
              ),
            ),
            color: bg,
          ),
          child: Row(
            children: [
              if (widget.leading != null) widget.leading!,
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.2,
                    color: fg,
                    decoration: TextDecoration.none,
                  ),
                  child: widget.child,
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 8),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hairline separator rendered between groups of [GlassMenuItem] rows.
class GlassMenuDivider extends StatelessWidget {
  const GlassMenuDivider({
    super.key,
    this.height = 12,
    this.indent = 14,
    this.endIndent = 14,
  });

  final double height;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return SizedBox(
      height: height,
      child: Center(
        child: Container(
          height: 0.5,
          margin: EdgeInsets.only(left: indent, right: endIndent),
          color: colors.separator,
        ),
      ),
    );
  }
}

/// Quiet translucent section header rendered inside `GlassMenu` matching
/// Apple's native iOS 27.2 `UIMenu` header anatomy.
class GlassMenuSectionHeader extends StatelessWidget {
  const GlassMenuSectionHeader({
    super.key,
    required this.title,
    this.height = 28,
    this.indentForSelectionColumn = true,
  });

  /// Section title label.
  final String title;

  /// Row height in logical pixels.
  final double height;

  /// Aligns the title with menu item titles when a leading selection column is
  /// present.
  final bool indentForSelectionColumn;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(
          left: indentForSelectionColumn ? 34 : 16,
          right: 14,
          top: 6,
          bottom: 2,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: colors.labelSecondary,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// Single interactive row usable inside `GlassMenu` or standalone inside
/// custom `GlassPopover` columns.
class GlassMenuItem extends StatefulWidget {
  const GlassMenuItem({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
    this.isSelected = false,
    this.isDestructive = false,
    this.enabled = true,
    this.onTap,
    this.height = 42,
    this.borderRadius = 21,
  });

  /// Primary row label.
  final String title;

  /// Optional leading icon widget.
  final Widget? icon;

  /// Optional trailing accessory (chevron, shortcut glyph).
  final Widget? trailing;

  /// Marks the item as active/selected with a leading checkmark inside
  /// `GlassMenu` or a trailing checkmark when used standalone.
  final bool isSelected;

  /// Styles the row in system destructive red.
  final bool isDestructive;

  /// Whether taps and hover states are active.
  final bool enabled;

  /// Action executed when tapped.
  final VoidCallback? onTap;

  /// Row height in logical pixels.
  final double height;

  /// Hover/press capsule corner radius.
  final double borderRadius;

  @override
  State<GlassMenuItem> createState() => _GlassMenuItemState();
}

class _GlassMenuItemState extends State<GlassMenuItem> {
  final Object _itemToken = Object();
  GlassMenuScope? _menuScope;
  bool _dragHighlighted = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextScope = GlassMenuScope.maybeOf(context);
    if (nextScope != _menuScope) {
      _menuScope?.highlightedItemToken.removeListener(_onDragHighlightChanged);
      _menuScope?.unregisterItem(_itemToken);
      _menuScope = nextScope;
      _menuScope?.highlightedItemToken.addListener(_onDragHighlightChanged);
      _dragHighlighted = _menuScope?.highlightedItemToken.value == _itemToken;
    }
    _menuScope?.registerItem(
      GlassMenuItemEntry(
        token: _itemToken,
        context: context,
        isInteractive: () => mounted && _interactive,
        activate: _handleTap,
      ),
    );
  }

  @override
  void dispose() {
    _menuScope?.highlightedItemToken.removeListener(_onDragHighlightChanged);
    _menuScope?.unregisterItem(_itemToken);
    super.dispose();
  }

  void _onDragHighlightChanged() {
    final next = _menuScope?.highlightedItemToken.value == _itemToken;
    if (next != _dragHighlighted && mounted) {
      setState(() => _dragHighlighted = next);
    }
  }

  void _handleTap() {
    if (!_interactive) return;
    final menuScope = _menuScope ?? GlassMenuScope.maybeOf(context);
    final callback = widget.onTap;
    menuScope?.onItemActivated();
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final menuScope = _menuScope;
    final baseFg = widget.isDestructive
        ? colors.destructive
        : colors.labelPrimary;
    final fg = widget.enabled ? baseFg : baseFg.withValues(alpha: 0.42);

    final effectiveTrailing = menuScope != null
        ? widget.trailing
        : (widget.trailing ??
              (widget.isSelected
                  ? ((widget.enabled && !widget.isDestructive)
                        ? GlassVibrantTint(
                            color: colors.accent,
                            child: const Icon(
                              CupertinoIcons.checkmark_alt,
                              size: 16,
                            ),
                          )
                        : Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 16,
                            color:
                                (widget.isDestructive
                                        ? colors.destructive
                                        : colors.accent)
                                    .withValues(
                                      alpha: widget.enabled ? 1.0 : 0.42,
                                    ),
                          ))
                  : null));

    final leadingChildren = <Widget>[
      if (menuScope != null && menuScope.hasSelectionColumn) ...[
        SizedBox(
          width: 20,
          child: widget.isSelected
              ? Center(
                  child: Icon(
                    CupertinoIcons.checkmark_alt,
                    size: 15,
                    color: widget.isDestructive ? colors.destructive : fg,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 6),
      ],
      if (widget.icon != null) ...[
        SizedBox(
          width: 22,
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(size: 17, color: fg),
              child: widget.icon!,
            ),
          ),
        ),
        const SizedBox(width: 10),
      ] else if (menuScope != null && menuScope.hasIconColumn) ...[
        const SizedBox(width: 32),
      ],
    ];

    return Semantics(
      button: true,
      enabled: _interactive,
      selected: widget.isSelected,
      label: widget.title,
      child: GlassActionRow(
        leading: leadingChildren.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: leadingChildren),
        trailing: effectiveTrailing,
        isDestructive: widget.isDestructive,
        enabled: widget.enabled,
        isHighlighted: _dragHighlighted,
        minHeight: widget.height,
        borderRadius: widget.borderRadius,
        padding: EdgeInsets.symmetric(
          horizontal: menuScope != null ? 8 : 12,
          vertical: 8,
        ),
        onTap: _interactive ? _handleTap : null,
        child: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15.5),
        ),
      ),
    );
  }
}
