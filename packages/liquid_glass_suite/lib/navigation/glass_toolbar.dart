import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Placement edge or floating mode for [GlassToolbar].
enum GlassToolbarPosition {
  /// Anchored along the bottom edge (enables bottom safe area by default).
  bottom,

  /// Anchored along the top edge (enables top safe area).
  top,

  /// Floating chrome detached from top and bottom safe areas.
  floating,
}

/// Descriptor for one floating Liquid Glass action capsule inside
/// [GlassToolbar].
@immutable
class GlassToolbarCluster {
  const GlassToolbarCluster({
    required this.children,
    this.tintColor,
    this.prominent = false,
    this.padding,
    this.itemSpacing = 2,
    this.semanticLabel,
  });

  /// Action controls rendered horizontally inside the cluster pill.
  final List<Widget> children;

  /// Optional explicit glass tint color overriding [prominent].
  final Color? tintColor;

  /// Applies the active theme's [GlassColors.accent] tint when [tintColor] is
  /// `null`.
  final bool prominent;

  /// Inner padding override. Defaults to `EdgeInsets.zero` for single-item
  /// circular clusters and `EdgeInsets.symmetric(horizontal: 4)` otherwise.
  final EdgeInsetsGeometry? padding;

  /// Horizontal spacing between adjacent [children].
  final double itemSpacing;

  /// Optional accessibility label for the cluster group.
  final String? semanticLabel;
}

/// Multi-cluster floating iOS 27 Liquid Glass toolbar whose pills share one
/// [BackdropGroup] and enforce [GlassSurfaceStyle.solid] inside each capsule so
/// nested buttons never stack glass on glass.
class GlassToolbar extends StatelessWidget {
  const GlassToolbar({
    super.key,
    required this.clusters,
    this.position = GlassToolbarPosition.floating,
    this.height = 48,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: 16,
      vertical: 8,
    ),
    this.clusterSpacing = 12,
    this.alignment = MainAxisAlignment.spaceBetween,
    this.safeAreaBottom,
    this.semanticLabel,
  });

  /// Ordered action clusters displayed along the horizontal axis.
  final List<GlassToolbarCluster> clusters;

  /// Edge anchoring and default safe-area behavior.
  final GlassToolbarPosition position;

  /// Height of each floating cluster capsule in logical pixels.
  final double height;

  /// Outer directional padding applied inside the safe area.
  final EdgeInsetsGeometry padding;

  /// Horizontal gap between adjacent clusters.
  final double clusterSpacing;

  /// Main-axis distribution when horizontal width is bounded.
  final MainAxisAlignment alignment;

  /// Overrides bottom safe-area padding. Defaults to
  /// `position == GlassToolbarPosition.bottom`.
  final bool? safeAreaBottom;

  /// Optional accessibility label for the entire toolbar.
  final String? semanticLabel;

  Widget _buildCluster(
    GlassToolbarCluster cluster, {
    required Color accentColor,
  }) {
    final rowChildren = <Widget>[];
    for (var i = 0; i < cluster.children.length; i++) {
      if (i > 0 && cluster.itemSpacing > 0) {
        rowChildren.add(SizedBox(width: cluster.itemSpacing));
      }
      rowChildren.add(cluster.children[i]);
    }

    final isSingleItem = cluster.children.length == 1;
    Widget inner = InheritedGlassButtonStyle(
      style: GlassButtonStyle.plain,
      foregroundColor: cluster.prominent ? CupertinoColors.white : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: rowChildren,
      ),
    );
    if (cluster.prominent) {
      inner = DefaultTextStyle.merge(
        style: const TextStyle(color: CupertinoColors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: CupertinoColors.white),
          child: inner,
        ),
      );
    }

    Widget capsule = GlassContainer(
      role: GlassSurfaceRole.chrome,
      height: height,
      constraints: BoxConstraints(minWidth: height),
      alignment: Alignment.center,
      shape: LiquidRoundedSuperellipse(borderRadius: height / 2),
      tintColor: cluster.tintColor ?? (cluster.prominent ? accentColor : null),
      prominentSheen: cluster.prominent,
      padding:
          cluster.padding ??
          (isSingleItem
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 4)),
      child: InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: inner,
      ),
    );

    if (cluster.semanticLabel != null && cluster.semanticLabel!.isNotEmpty) {
      capsule = Semantics(
        container: true,
        explicitChildNodes: true,
        label: cluster.semanticLabel,
        child: capsule,
      );
    }

    return capsule;
  }

  @override
  Widget build(BuildContext context) {
    if (clusters.isEmpty) return const SizedBox.shrink();

    final colors = GlassTheme.colorsOf(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final clusterWidgets = [
      for (final cluster in clusters)
        _buildCluster(cluster, accentColor: colors.accent),
    ];

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedWidth = constraints.hasBoundedWidth;
        final isDistributed =
            hasBoundedWidth &&
            (alignment == MainAxisAlignment.spaceBetween ||
                alignment == MainAxisAlignment.spaceAround ||
                alignment == MainAxisAlignment.spaceEvenly);

        final rowChildren = <Widget>[];
        for (var i = 0; i < clusterWidgets.length; i++) {
          if (i > 0 && !isDistributed && clusterSpacing > 0) {
            rowChildren.add(SizedBox(width: clusterSpacing));
          }
          rowChildren.add(clusterWidgets[i]);
        }

        return Row(
          mainAxisSize: hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: hasBoundedWidth
              ? alignment
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: rowChildren,
        );
      },
    );

    if (!reduceTransparency) {
      content = BackdropGroup(child: content);
    }

    content = Padding(padding: padding, child: content);

    final applyTopSafeArea = position == GlassToolbarPosition.top;
    final applyBottomSafeArea =
        safeAreaBottom ?? (position == GlassToolbarPosition.bottom);
    if (applyTopSafeArea || applyBottomSafeArea) {
      content = SafeArea(
        top: applyTopSafeArea,
        bottom: applyBottomSafeArea,
        child: content,
      );
    }

    if (semanticLabel != null && semanticLabel!.isNotEmpty) {
      content = Semantics(
        container: true,
        explicitChildNodes: true,
        label: semanticLabel,
        child: content,
      );
    }

    return content;
  }
}
