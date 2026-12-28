import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../motion/glass_scroll_edge_effect.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Presentation style for [GlassNavigationBar].
enum GlassNavigationBarStyle {
  /// Compact single-row bar with a centered title and optional subtitle.
  inline,

  /// Two-row header with a collapsing start-aligned large title that hands off
  /// to the centered inline title as scroll offset increases.
  largeTitle,
}

/// Floating iOS 27 Liquid Glass navigation bar with optional automatic back
/// button, grouped trailing action pill, scroll-driven large-title collapse via
/// [GlassScrollChromeScope], and shared [BackdropGroup] sampling.
class GlassNavigationBar extends StatefulWidget {
  const GlassNavigationBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.trailing = const [],
    this.groupTrailing = true,
    this.style = GlassNavigationBarStyle.inline,
    this.collapseProgress,
    this.collapseDistance = 44.0,
    this.automaticallyImplyLeading = true,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: 16,
      vertical: 8,
    ),
    this.barHeight = 44,
    this.bottom,
    this.safeAreaTop = true,
  });

  /// Primary title displayed centered in [GlassNavigationBarStyle.inline] mode
  /// and start-aligned below the action row in
  /// [GlassNavigationBarStyle.largeTitle] mode.
  final Widget? title;

  /// Optional secondary caption displayed beneath the inline title.
  final Widget? subtitle;

  /// Optional leading control. When `null` and [automaticallyImplyLeading] is
  /// `true`, an automatic circular back button is shown if the enclosing
  /// [Navigator] can pop.
  final Widget? leading;

  /// Trailing action controls. When [groupTrailing] is `true` and more than one
  /// action is provided, they share one floating [GlassContainer] pill with
  /// [GlassSurfaceStyle.solid] enforced inside.
  final List<Widget> trailing;

  /// Groups multiple [trailing] actions into one shared floating glass pill.
  final bool groupTrailing;

  /// Inline or collapsing large-title layout mode.
  final GlassNavigationBarStyle style;

  /// Explicit collapse progress in `0.0..1.0`. When `null`, subscribes to the
  /// nearest [GlassScrollChromeScope] and maps
  /// `(scrollOffset / collapseDistance).clamp(0.0, 1.0)`.
  final double? collapseProgress;

  /// Vertical scroll distance (logical px) over which [largeTitle] collapses to
  /// the inline title. Values `<= 0` step immediately to `1.0` when scrolled.
  final double collapseDistance;

  /// Inserts a circular [GlassIconButton] back button when [leading] is `null`
  /// and `Navigator.maybeOf(context)?.canPop() == true`.
  final bool automaticallyImplyLeading;

  /// Outer directional padding applied inside the safe area.
  final EdgeInsetsGeometry padding;

  /// Nominal height of the action row and floating pill chrome.
  final double barHeight;

  /// Optional widget displayed beneath the navigation header inside the shared
  /// [BackdropGroup] (e.g. a search bar or segmented control).
  final Widget? bottom;

  /// Applies top [SafeArea] padding to clear status bars and display cutouts.
  final bool safeAreaTop;

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar> {
  ValueListenable<GlassScrollChromeState>? _scrollListenable;
  double _scrollProgress = 0.0;

  bool get _tracksScroll =>
      widget.collapseProgress == null &&
      widget.style == GlassNavigationBarStyle.largeTitle &&
      widget.title != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextListenable = GlassScrollChromeScope.maybeOf(context);
    if (nextListenable != _scrollListenable) {
      _scrollListenable?.removeListener(_onScrollChromeChanged);
      _scrollListenable = nextListenable;
    }
    if (_tracksScroll) {
      _scrollListenable?.removeListener(_onScrollChromeChanged);
      _scrollListenable?.addListener(_onScrollChromeChanged);
      _scrollProgress = _progressForState(_scrollListenable?.value);
    } else {
      _scrollListenable?.removeListener(_onScrollChromeChanged);
    }
  }

  @override
  void didUpdateWidget(GlassNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasTracking =
        oldWidget.collapseProgress == null &&
        oldWidget.style == GlassNavigationBarStyle.largeTitle &&
        oldWidget.title != null;
    if (wasTracking != _tracksScroll) {
      _scrollListenable?.removeListener(_onScrollChromeChanged);
      if (_tracksScroll) {
        _scrollListenable?.addListener(_onScrollChromeChanged);
        _scrollProgress = _progressForState(_scrollListenable?.value);
      }
    } else if (_tracksScroll &&
        oldWidget.collapseDistance != widget.collapseDistance) {
      _scrollProgress = _progressForState(_scrollListenable?.value);
    }
  }

  @override
  void dispose() {
    _scrollListenable?.removeListener(_onScrollChromeChanged);
    super.dispose();
  }

  double _progressForState(GlassScrollChromeState? state) {
    final offset = state?.scrollOffset ?? 0.0;
    if (widget.collapseDistance <= 0) {
      return offset > 0 ? 1.0 : 0.0;
    }
    return (offset / widget.collapseDistance).clamp(0.0, 1.0);
  }

  void _onScrollChromeChanged() {
    if (!mounted || !_tracksScroll) return;
    final next = _progressForState(_scrollListenable?.value);
    if ((next - _scrollProgress).abs() < 0.0005 &&
        !(next == 0.0 && _scrollProgress != 0.0) &&
        !(next == 1.0 && _scrollProgress != 1.0)) {
      return;
    }
    setState(() => _scrollProgress = next);
  }

  Widget? _resolveLeading(BuildContext context, bool isRtl) {
    if (widget.leading != null) return widget.leading;
    if (!widget.automaticallyImplyLeading) return null;
    final navigator = Navigator.maybeOf(context);
    if (navigator == null || !navigator.canPop()) return null;
    final route = ModalRoute.of(context);
    if (route != null && route.isFirst) return null;
    return GlassIconButton(
      size: widget.barHeight,
      semanticLabel: 'Back',
      icon: Icon(
        isRtl ? CupertinoIcons.chevron_forward : CupertinoIcons.chevron_back,
      ),
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }

  Widget? _resolveTrailing() {
    if (widget.trailing.isEmpty) return null;
    if (widget.trailing.length == 1) return widget.trailing.first;

    final children = <Widget>[];
    for (var i = 0; i < widget.trailing.length; i++) {
      if (i > 0 && !widget.groupTrailing) {
        children.add(const SizedBox(width: 8));
      }
      children.add(widget.trailing[i]);
    }

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );

    if (!widget.groupTrailing) return row;

    return GlassContainer(
      height: widget.barHeight,
      shape: LiquidRoundedSuperellipse(borderRadius: widget.barHeight / 2),
      role: GlassSurfaceRole.chrome,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: InheritedGlassButtonStyle(
          style: GlassButtonStyle.plain,
          child: row,
        ),
      ),
    );
  }

  Widget? _buildInlineTitle({
    required BuildContext context,
    required double opacity,
    required bool isHeader,
    required bool excludeSemantics,
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    final title = widget.title;
    final subtitle = widget.subtitle;
    if (title == null && subtitle == null) return null;

    Widget? titleNode;
    if (title != null) {
      titleNode = DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          height: 1.2,
          color: primaryColor,
          decoration: TextDecoration.none,
        ),
        child: title,
      );
    }

    Widget? subtitleNode;
    if (subtitle != null) {
      subtitleNode = DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.15,
          color: secondaryColor,
          decoration: TextDecoration.none,
        ),
        child: subtitle,
      );
    }

    Widget content;
    if (titleNode != null && subtitleNode != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: titleNode),
          const SizedBox(height: 1),
          Flexible(child: subtitleNode),
        ],
      );
    } else {
      content = titleNode ?? subtitleNode!;
    }

    // Wrap only text/caption content in Opacity, never live LiquidGlass.
    if (opacity < 0.999) {
      content = Opacity(opacity: opacity, child: content);
    }
    if (opacity <= 0.001 || excludeSemantics) {
      return ExcludeSemantics(child: content);
    }
    if (isHeader && titleNode != null) {
      return Semantics(header: true, child: content);
    }
    return content;
  }

  Widget _buildLargeTitle({
    required double heightFactor,
    required double opacity,
    required bool isHeader,
    required bool excludeSemantics,
    required Color primaryColor,
  }) {
    Widget content = Padding(
      padding: const EdgeInsetsDirectional.only(top: 6),
      child: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.37,
          height: 1.12,
          color: primaryColor,
          decoration: TextDecoration.none,
        ),
        child: widget.title!,
      ),
    );

    if (opacity < 0.999) {
      content = Opacity(opacity: opacity, child: content);
    }
    if (opacity <= 0.001 || excludeSemantics) {
      content = ExcludeSemantics(child: content);
    } else if (isHeader) {
      content = Semantics(header: true, child: content);
    }

    return ClipRect(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        heightFactor: heightFactor,
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final colors = GlassTheme.colorsOf(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final isLargeTitle =
        widget.style == GlassNavigationBarStyle.largeTitle &&
        widget.title != null;

    final t = (widget.collapseProgress ?? _scrollProgress).clamp(0.0, 1.0);
    final inlineTitleOpacity = isLargeTitle
        ? ((t - 0.45) / 0.55).clamp(0.0, 1.0)
        : 1.0;
    final largeTitleOpacity = isLargeTitle
        ? (1.0 - (t / 0.55)).clamp(0.0, 1.0)
        : 0.0;
    final largeTitleHeightFactor = isLargeTitle ? (1.0 - t) : 0.0;
    final largeTitleIsHeader =
        isLargeTitle && largeTitleOpacity > inlineTitleOpacity;

    final leadingWidget = _resolveLeading(context, isRtl);
    final trailingWidget = _resolveTrailing();
    final middleWidget = _buildInlineTitle(
      context: context,
      opacity: inlineTitleOpacity,
      isHeader: !largeTitleIsHeader,
      excludeSemantics: isLargeTitle && largeTitleIsHeader,
      primaryColor: colors.labelPrimary,
      secondaryColor: colors.labelSecondary,
    );

    final textScaler = MediaQuery.textScalerOf(context);
    final scaledInlineHeight = (widget.title != null || widget.subtitle != null)
        ? (widget.title != null ? textScaler.scale(17) * 1.2 : 0.0) +
              (widget.subtitle != null ? textScaler.scale(12) * 1.15 : 0.0) +
              (widget.title != null && widget.subtitle != null ? 4.0 : 0.0)
        : 0.0;
    final rowHeight = math.max(widget.barHeight, scaledInlineHeight);

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: rowHeight,
          child: NavigationToolbar(
            leading: leadingWidget,
            middle: middleWidget,
            trailing: trailingWidget,
            middleSpacing: 8,
          ),
        ),
        if (isLargeTitle)
          _buildLargeTitle(
            heightFactor: largeTitleHeightFactor,
            opacity: largeTitleOpacity,
            isHeader: largeTitleIsHeader,
            excludeSemantics: !largeTitleIsHeader,
            primaryColor: colors.labelPrimary,
          ),
        if (widget.bottom != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8),
            child: widget.bottom!,
          ),
      ],
    );

    if (!reduceTransparency) {
      content = BackdropGroup(child: content);
    }

    content = Padding(padding: widget.padding, child: content);

    if (widget.safeAreaTop) {
      content = SafeArea(bottom: false, child: content);
    }

    return content;
  }
}
