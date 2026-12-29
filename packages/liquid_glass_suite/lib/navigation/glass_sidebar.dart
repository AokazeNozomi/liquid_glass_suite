import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../surfaces/glass_container.dart';
import '../surfaces/glass_vibrant_tint.dart';
import '../theme/glass_colors.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Descriptor for a single selectable destination row inside [GlassSidebar].
@immutable
class GlassSidebarItem<T> {
  const GlassSidebarItem({
    required this.value,
    required this.icon,
    this.activeIcon,
    required this.label,
    this.badgeCount,
    this.trailing,
    this.enabled = true,
    this.semanticLabel,
  });

  /// Identifier passed to [GlassSidebar.onSelected] when this item is activated.
  final T value;

  /// Leading icon displayed when unselected (or active if [activeIcon] is null).
  final Widget icon;

  /// Optional alternate icon displayed when selected.
  final Widget? activeIcon;

  /// Primary text label for the destination.
  final String label;

  /// Optional badge count rendered as a pill when greater than `0` (capped at `99+`).
  final int? badgeCount;

  /// Optional trailing widget rendered after the label and badge.
  final Widget? trailing;

  /// Whether the item can be selected or activated.
  final bool enabled;

  /// Optional accessibility label override.
  final String? semanticLabel;
}

/// Group of [GlassSidebarItem] entries inside [GlassSidebar] with an optional
/// header and collapsible disclosure toggle.
@immutable
class GlassSidebarSection<T> {
  const GlassSidebarSection({
    this.title,
    required this.items,
    this.collapsible = false,
    this.initiallyExpanded = true,
  });

  /// Optional section header label.
  final String? title;

  /// Ordered items within this section.
  final List<GlassSidebarItem<T>> items;

  /// Whether tapping the section header collapses and expands [items].
  final bool collapsible;

  /// Initial expanded state when [collapsible] is `true`.
  final bool initiallyExpanded;
}

/// Floating iOS 27 Liquid Glass navigation sidebar with collapsible sections,
/// keyboard navigation, badges, and solid interior surface wells.
///
/// All interior content (`header`, sections, rows, and `footer`) is wrapped in
/// [InheritedGlassSurfaceStyle] with [GlassSurfaceStyle.solid] so nested
/// controls never stack live glass shaders over the sidebar surface.
class GlassSidebar<T> extends StatefulWidget {
  const GlassSidebar({
    super.key,
    required this.sections,
    required this.selectedValue,
    required this.onSelected,
    this.header,
    this.footer,
    this.width = 280,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.all(12),
    this.surfaceStyle,
    this.useOwnLayer = false,
    this.enableHaptics = true,
    this.semanticLabel,
  });

  /// Ordered navigation sections rendered in the scrollable body.
  final List<GlassSidebarSection<T>> sections;

  /// Currently selected destination value, or `null` when nothing is selected.
  final T? selectedValue;

  /// Called when an enabled item is tapped or activated via keyboard.
  final ValueChanged<T> onSelected;

  /// Optional fixed header displayed above the scrollable sections.
  final Widget? header;

  /// Optional fixed footer displayed below the scrollable sections.
  final Widget? footer;

  /// Preferred logical width of the floating sidebar container.
  final double width;

  /// Corner radius of the outer continuous superellipse shape.
  final double borderRadius;

  /// Inner padding between the glass silhouette and interior content.
  final EdgeInsetsGeometry padding;

  /// Overrides [InheritedGlassSurfaceStyle.of] for the outer sidebar surface.
  final GlassSurfaceStyle? surfaceStyle;

  /// Forces the outer sidebar surface onto its own [LiquidGlassLayer].
  final bool useOwnLayer;

  /// Emits [GlassFeedbackKind.selection] when changing selection.
  final bool enableHaptics;

  /// Optional accessibility label for the sidebar container.
  final String? semanticLabel;

  @override
  State<GlassSidebar<T>> createState() => _GlassSidebarState<T>();
}

class _GlassSidebarState<T> extends State<GlassSidebar<T>> {
  final Map<int, bool> _expanded = <int, bool>{};

  @override
  void initState() {
    super.initState();
    _syncExpandedDefaults();
  }

  @override
  void didUpdateWidget(GlassSidebar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _expanded.removeWhere((index, _) => index >= widget.sections.length);
    for (var i = 0; i < widget.sections.length; i++) {
      _expanded.putIfAbsent(i, () => widget.sections[i].initiallyExpanded);
    }
  }

  void _syncExpandedDefaults() {
    for (var i = 0; i < widget.sections.length; i++) {
      _expanded[i] = widget.sections[i].initiallyExpanded;
    }
  }

  bool _isSectionExpanded(int index) {
    final section = widget.sections[index];
    if (!section.collapsible) return true;
    return _expanded[index] ?? section.initiallyExpanded;
  }

  void _toggleSection(int index) {
    final section = widget.sections[index];
    if (!section.collapsible) return;
    setState(() {
      _expanded[index] = !_isSectionExpanded(index);
    });
  }

  void _handleItemActivate(GlassSidebarItem<T> item) {
    if (!item.enabled) return;
    if (widget.enableHaptics && item.value != widget.selectedValue) {
      GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.selection);
    }
    widget.onSelected(item.value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final effectiveStyle =
        widget.surfaceStyle ?? InheritedGlassSurfaceStyle.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final isLiveGlass =
        effectiveStyle == GlassSurfaceStyle.glass && !reduceTransparency;
    final highContrast = GlassTheme.highContrastOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final sectionsColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _SidebarSectionView<T>(
            section: widget.sections[i],
            selectedValue: widget.selectedValue,
            isExpanded: _isSectionExpanded(i),
            isRtl: isRtl,
            isLiveGlass: isLiveGlass,
            colors: colors,
            highContrast: highContrast,
            animationDuration: duration,
            onToggleExpanded: () => _toggleSection(i),
            onItemActivate: _handleItemActivate,
          ),
        ],
      ],
    );

    final body = LayoutBuilder(
      builder: (context, constraints) {
        final hasHeader = widget.header != null;
        final hasFooter = widget.footer != null;

        if (constraints.hasBoundedHeight) {
          return Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasHeader) ...[widget.header!, const SizedBox(height: 10)],
              Expanded(child: SingleChildScrollView(child: sectionsColumn)),
              if (hasFooter) ...[const SizedBox(height: 10), widget.footer!],
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasHeader) ...[widget.header!, const SizedBox(height: 10)],
            sectionsColumn,
            if (hasFooter) ...[const SizedBox(height: 10), widget.footer!],
          ],
        );
      },
    );

    Widget sidebar = GlassContainer(
      width: widget.width,
      role: GlassSurfaceRole.sidebar,
      shape: LiquidRoundedSuperellipse(borderRadius: widget.borderRadius),
      tintColor: (isDark && isLiveGlass)
          ? colors.accent.withValues(alpha: 0.03)
          : null,
      surfaceStyle: widget.surfaceStyle,
      useOwnLayer: widget.useOwnLayer,
      padding: widget.padding,
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: DefaultTextStyle.merge(
          style: GlassTheme.defaultTextStyleOf(context),
          child: body,
        ),
      ),
    );

    if (widget.semanticLabel != null) {
      sidebar = Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: sidebar,
      );
    }

    return sidebar;
  }
}

class _SidebarSectionView<T> extends StatelessWidget {
  const _SidebarSectionView({
    required this.section,
    required this.selectedValue,
    required this.isExpanded,
    required this.isRtl,
    required this.isLiveGlass,
    required this.colors,
    required this.highContrast,
    required this.animationDuration,
    required this.onToggleExpanded,
    required this.onItemActivate,
  });

  final GlassSidebarSection<T> section;
  final T? selectedValue;
  final bool isExpanded;
  final bool isRtl;
  final bool isLiveGlass;
  final GlassColors colors;
  final bool highContrast;
  final Duration animationDuration;
  final VoidCallback onToggleExpanded;
  final ValueChanged<GlassSidebarItem<T>> onItemActivate;

  @override
  Widget build(BuildContext context) {
    final itemsColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < section.items.length; i++) ...[
          if (i > 0) const SizedBox(height: 2),
          _SidebarItemRow<T>(
            item: section.items[i],
            isSelected: section.items[i].value == selectedValue,
            isLiveGlass: isLiveGlass,
            colors: colors,
            highContrast: highContrast,
            animationDuration: animationDuration,
            onActivate: () => onItemActivate(section.items[i]),
          ),
        ],
      ],
    );

    final title = section.title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          _SidebarSectionHeader(
            title: title,
            collapsible: section.collapsible,
            isExpanded: isExpanded,
            isRtl: isRtl,
            colors: colors,
            onToggle: onToggleExpanded,
          ),
          const SizedBox(height: 4),
        ],
        if (section.collapsible)
          if (animationDuration == Duration.zero)
            if (isExpanded) itemsColumn else const SizedBox.shrink()
          else
            ClipRect(
              child: AnimatedSize(
                duration: animationDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: isExpanded
                    ? itemsColumn
                    : const SizedBox(width: double.infinity, height: 0),
              ),
            )
        else
          itemsColumn,
      ],
    );
  }
}

class _SidebarSectionHeader extends StatefulWidget {
  const _SidebarSectionHeader({
    required this.title,
    required this.collapsible,
    required this.isExpanded,
    required this.isRtl,
    required this.colors,
    required this.onToggle,
  });

  final String title;
  final bool collapsible;
  final bool isExpanded;
  final bool isRtl;
  final GlassColors colors;
  final VoidCallback onToggle;

  @override
  State<_SidebarSectionHeader> createState() => _SidebarSectionHeaderState();
}

class _SidebarSectionHeaderState extends State<_SidebarSectionHeader> {
  static const Map<ShortcutActivator, Intent> _activateShortcuts =
      <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      };

  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: widget.colors.labelSecondary,
      decoration: TextDecoration.none,
    );

    if (!widget.collapsible) {
      return Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 4,
          ),
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          ),
        ),
      );
    }

    final chevronIcon = widget.isExpanded
        ? CupertinoIcons.chevron_down
        : (widget.isRtl
              ? CupertinoIcons.chevron_left
              : CupertinoIcons.chevron_right);

    final backgroundColor = _hovered
        ? widget.colors.hoverFill
        : const Color(0x00000000);
    final border = _focused
        ? Border.all(
            color: widget.colors.accent.withValues(alpha: 0.75),
            width: 1.5,
          )
        : null;

    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      shortcuts: _activateShortcuts,
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onToggle();
            return null;
          },
        ),
      },
      onShowHoverHighlight: (value) {
        if (_hovered != value) setState(() => _hovered = value);
      },
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      child: Semantics(
        header: true,
        button: true,
        expanded: widget.isExpanded,
        label: widget.title,
        onTap: widget.onToggle,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onToggle,
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: border,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      chevronIcon,
                      size: 13,
                      color: widget.colors.labelTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItemRow<T> extends StatefulWidget {
  const _SidebarItemRow({
    required this.item,
    required this.isSelected,
    required this.isLiveGlass,
    required this.colors,
    required this.highContrast,
    required this.animationDuration,
    required this.onActivate,
  });

  final GlassSidebarItem<T> item;
  final bool isSelected;
  final bool isLiveGlass;
  final GlassColors colors;
  final bool highContrast;
  final Duration animationDuration;
  final VoidCallback onActivate;

  @override
  State<_SidebarItemRow<T>> createState() => _SidebarItemRowState<T>();
}

class _SidebarItemRowState<T> extends State<_SidebarItemRow<T>> {
  static const Map<ShortcutActivator, Intent> _activateShortcuts =
      <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      };

  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final colors = widget.colors;
    final isSelected = widget.isSelected;
    final enabled = item.enabled;
    final isActiveSelected = isSelected && enabled;

    final badgeCount = item.badgeCount ?? 0;
    final hasBadge = badgeCount > 0;
    final badgeText = badgeCount > 99 ? '99+' : '$badgeCount';
    final semanticBase = item.semanticLabel ?? item.label;
    final fullLabel = hasBadge ? '$semanticBase, $badgeText' : semanticBase;

    final Color leadingColor;
    final Color textColor;
    final Color trailingColor;
    if (!enabled) {
      final muted = colors.labelTertiary.withValues(alpha: 0.42);
      leadingColor = muted;
      textColor = muted;
      trailingColor = muted;
    } else if (isActiveSelected) {
      leadingColor = CupertinoColors.white;
      textColor = CupertinoColors.white;
      trailingColor = CupertinoColors.white;
    } else {
      leadingColor = colors.accent;
      textColor = colors.labelPrimary;
      trailingColor = colors.labelSecondary;
    }

    final Color backgroundColor;
    if (!enabled || isActiveSelected) {
      backgroundColor = const Color(0x00000000);
    } else if (_hovered) {
      backgroundColor = colors.hoverFill;
    } else {
      backgroundColor = const Color(0x00000000);
    }

    final Border? border;
    if (!enabled) {
      border = null;
    } else if (_focused) {
      border = Border.all(
        color: isActiveSelected
            ? CupertinoColors.white
            : colors.accent.withValues(alpha: 0.8),
        width: 1.5,
      );
    } else if (isActiveSelected && widget.highContrast) {
      border = Border.all(color: CupertinoColors.white, width: 1.0);
    } else {
      border = null;
    }

    final badgeBackground = enabled
        ? colors.destructive
        : colors.destructive.withValues(alpha: 0.38);
    final badgeForeground = enabled
        ? CupertinoColors.white
        : CupertinoColors.white.withValues(alpha: 0.65);

    final leadingIcon = IconTheme.merge(
      data: IconThemeData(size: 19, color: leadingColor),
      child: isSelected ? (item.activeIcon ?? item.icon) : item.icon,
    );

    final leadingAndLabel = ExcludeSemantics(
      child: Row(
        children: [
          leadingIcon,
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: textColor,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          if (hasBadge) ...[
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: badgeBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeForeground,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final rowContent = AnimatedContainer(
      duration: widget.animationDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: border,
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      child: Row(
        children: [
          Expanded(child: leadingAndLabel),
          if (item.trailing != null) ...[
            const SizedBox(width: 8),
            DefaultTextStyle.merge(
              style: TextStyle(color: trailingColor),
              child: IconTheme.merge(
                data: IconThemeData(size: 16, color: trailingColor),
                child: item.trailing!,
              ),
            ),
          ],
        ],
      ),
    );

    final visual = isActiveSelected
        ? Stack(
            children: [
              Positioned.fill(
                child: GlassVibrantTint.fill(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(12),
                  enabled: widget.isLiveGlass,
                ),
              ),
              rowContent,
            ],
          )
        : rowContent;

    return FocusableActionDetector(
      enabled: enabled,
      mouseCursor: enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      shortcuts: _activateShortcuts,
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            if (enabled) widget.onActivate();
            return null;
          },
        ),
      },
      onShowHoverHighlight: (value) {
        if (_hovered != value) setState(() => _hovered = value);
      },
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      child: Semantics(
        explicitChildNodes: item.trailing != null,
        button: true,
        selected: isSelected,
        enabled: enabled,
        label: fullLabel,
        onTap: enabled ? widget.onActivate : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? widget.onActivate : null,
          child: visual,
        ),
      ),
    );
  }
}
