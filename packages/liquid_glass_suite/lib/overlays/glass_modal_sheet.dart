import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Height detent modes for [GlassModalSheet].
enum GlassSheetDetent {
  /// Shrink-wraps the sheet content up to the safe viewport height.
  fitted,

  /// Half-screen height detent (`~52%`).
  medium,

  /// Full-height safe detent (`~92%`).
  large,
}

/// Dismissal policy for [GlassModalSheet].
enum GlassSheetMode {
  /// Allows barrier tap and swipe-down dismissal.
  dismissible,

  /// Prevents barrier/drag dismissal unless popped programmatically.
  persistent,
}

/// Floating `38pt` Apple iOS 27.2 Liquid Glass modal sheet backed by
/// [LiquidGlass.withOwnLayer] + [LiquidGlassVisibility] with rubber-band drag
/// physics and automatic `InheritedGlassSurfaceStyle(solid)`.
class GlassModalSheet extends StatefulWidget {
  const GlassModalSheet({
    super.key,
    required this.child,
    this.detent = GlassSheetDetent.fitted,
    this.mode = GlassSheetMode.dismissible,
    this.isDismissible = true,
    this.showDragIndicator = true,
    this.borderRadius = 38,
    this.horizontalMargin = 12,
    this.bottomMargin = 12,
    this.onRequestDismiss,
  });

  final Widget child;
  final GlassSheetDetent detent;
  final GlassSheetMode mode;
  final bool isDismissible;
  final bool showDragIndicator;
  final double borderRadius;
  final double horizontalMargin;
  final double bottomMargin;
  final VoidCallback? onRequestDismiss;

  /// Presents a floating Liquid Glass modal sheet route.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    GlassSheetDetent detent = GlassSheetDetent.fitted,
    GlassSheetMode mode = GlassSheetMode.dismissible,
    bool isDismissible = true,
    bool showDragIndicator = true,
    double borderRadius = 38,
    double horizontalMargin = 12,
    double bottomMargin = 12,
    Color? barrierColor,
    bool useRootNavigator = true,
  }) {
    final capturedTheme = GlassTheme.capture(context);
    final canDismiss = isDismissible && mode == GlassSheetMode.dismissible;
    final isDark = capturedTheme.brightness == Brightness.dark;
    final effectiveBarrier =
        barrierColor ??
        (isDark ? const Color(0x6B000000) : const Color(0x3D000000));

    return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
      _GlassModalSheetRoute<T>(
        builder: builder,
        detent: detent,
        mode: mode,
        isDismissible: canDismiss,
        showDragIndicator: showDragIndicator,
        borderRadius: borderRadius,
        horizontalMargin: horizontalMargin,
        bottomMargin: bottomMargin,
        barrierColor: effectiveBarrier,
        capturedTheme: capturedTheme,
      ),
    );
  }

  @override
  State<GlassModalSheet> createState() => _GlassModalSheetState();
}

class _GlassModalSheetState extends State<GlassModalSheet>
    with SingleTickerProviderStateMixin {
  static const SpringDescription _snapSpring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 30.0,
  );

  late final AnimationController _dragOffsetController =
      AnimationController.unbounded(vsync: this, value: 0.0);

  bool get _canDismiss =>
      widget.isDismissible && widget.mode == GlassSheetMode.dismissible;

  @override
  void dispose() {
    _dragOffsetController.dispose();
    super.dispose();
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    final raw = _dragOffsetController.value + details.delta.dy;
    if (raw < 0) {
      final resisted = -raw.abs() / (1.0 + raw.abs() / 120.0);
      _dragOffsetController.value = resisted;
    } else if (_canDismiss) {
      _dragOffsetController.value = raw;
    } else {
      final resisted = raw / (1.0 + raw / 90.0);
      _dragOffsetController.value = resisted;
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dy;
    final offset = _dragOffsetController.value;
    if (_canDismiss && (velocity > 550 || offset > 96)) {
      if (widget.onRequestDismiss != null) {
        widget.onRequestDismiss!();
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }
    if (GlassTheme.reduceMotionOf(context)) {
      _dragOffsetController.value = 0.0;
      return;
    }
    _dragOffsetController.animateWith(
      SpringSimulation(_snapSpring, offset, 0.0, velocity / 600.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    final spec = GlassPresets.resolve(
      brightness: brightness,
      profile: theme.profile,
      role: GlassSurfaceRole.sheet,
      tintAmount: theme.tintAmount,
      highContrast: highContrast,
    );

    final media = MediaQuery.of(context);
    final maxAllowedHeight = math.max(
      180.0,
      media.size.height -
          media.padding.top -
          media.viewInsets.bottom -
          widget.bottomMargin -
          20,
    );
    final double? fixedHeight = switch (widget.detent) {
      GlassSheetDetent.fitted => null,
      GlassSheetDetent.medium => math.min(
        maxAllowedHeight,
        media.size.height * 0.52,
      ),
      GlassSheetDetent.large => math.min(
        maxAllowedHeight,
        media.size.height * 0.92,
      ),
    };

    final sheetShape = LiquidRoundedSuperellipse(
      borderRadius: widget.borderRadius,
    );

    final Widget content = InheritedGlassSurfaceStyle(
      surfaceStyle: GlassSurfaceStyle.solid,
      child: DefaultTextStyle(
        style: baseTextStyle,
        child: Column(
          mainAxisSize: fixedHeight == null
              ? MainAxisSize.min
              : MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showDragIndicator)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Center(
                  child: Container(
                    width: 38,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0x4DFFFFFF)
                          : const Color(0x38000000),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
              ),
            if (fixedHeight == null)
              Flexible(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: widget.child,
                ),
              )
            else
              Expanded(child: widget.child),
          ],
        ),
      ),
    );

    Widget sheet = ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: maxAllowedHeight,
        minHeight: fixedHeight ?? 0,
      ),
      child: SizedBox(
        height: fixedHeight,
        child: reduceTransparency
            ? DecoratedBox(
                decoration: ShapeDecoration(
                  shape: sheetShape.copyWith(
                    side: BorderSide(
                      color: spec.borderColor,
                      width: spec.borderWidth,
                    ),
                  ),
                  color: spec.opaqueFillColor,
                  shadows: spec.shadows,
                ),
                child: ClipPath(
                  clipper: ShapeBorderClipper(shape: sheetShape),
                  child: content,
                ),
              )
            : LiquidGlass.withOwnLayer(
                shape: sheetShape,
                settings: spec.settings,
                appearance: spec.appearance,
                shadows: spec.shadows,
                fake: false,
                clipBehavior: Clip.antiAlias,
                child: content,
              ),
      ),
    );

    sheet = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _handleVerticalDragUpdate,
      onVerticalDragEnd: _handleVerticalDragEnd,
      onVerticalDragCancel: () {
        if (GlassTheme.reduceMotionOf(context)) {
          _dragOffsetController.value = 0.0;
          return;
        }
        _dragOffsetController.animateWith(
          SpringSimulation(_snapSpring, _dragOffsetController.value, 0.0, 0.0),
        );
      },
      child: sheet,
    );

    return AnimatedBuilder(
      animation: _dragOffsetController,
      child: sheet,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _dragOffsetController.value),
          child: child,
        );
      },
    );
  }
}

class _GlassModalSheetRoute<T> extends PopupRoute<T> {
  _GlassModalSheetRoute({
    required this.builder,
    required this.detent,
    required this.mode,
    required this.isDismissible,
    required this.showDragIndicator,
    required this.borderRadius,
    required this.horizontalMargin,
    required this.bottomMargin,
    required this._barrierColor,
    required this.capturedTheme,
  });

  final WidgetBuilder builder;
  final GlassSheetDetent detent;
  final GlassSheetMode mode;
  final bool isDismissible;
  final bool showDragIndicator;
  final double borderRadius;
  final double horizontalMargin;
  final double bottomMargin;
  final Color _barrierColor;
  final GlassCapturedTheme capturedTheme;

  @override
  Color? get barrierColor => _barrierColor;

  @override
  bool get barrierDismissible => isDismissible;

  @override
  String? get barrierLabel => 'Dismiss sheet';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPad = math.max(
      bottomMargin,
      safeBottom > 0 ? safeBottom : bottomMargin,
    );

    final effectiveBottom = viewInsetBottom > 0
        ? viewInsetBottom + bottomMargin
        : bottomPad;
    final page = CallbackShortcuts(
      bindings: isDismissible
          ? {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  Navigator.of(context).maybePop(),
            }
          : const {},
      child: Focus(
        autofocus: true,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalMargin,
              0,
              horizontalMargin,
              effectiveBottom,
            ),
            child: GlassModalSheet(
              detent: detent,
              mode: mode,
              isDismissible: isDismissible,
              showDragIndicator: showDragIndicator,
              borderRadius: borderRadius,
              horizontalMargin: horizontalMargin,
              bottomMargin: bottomMargin,
              onRequestDismiss: () => Navigator.of(context).maybePop(),
              child: MediaQuery.removeViewInsets(
                context: context,
                removeBottom: true,
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
    );
    return capturedTheme.wrap(page);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = GlassDirectedCurveAnimation(parent: animation);
    final reduceMotion = capturedTheme.glassTheme.reduceMotion ?? false;
    final reduceTransparency =
        capturedTheme.glassTheme.reduceTransparency ?? false;
    final vis = curved.value.clamp(0.0, 1.0);
    if (reduceMotion) {
      return reduceTransparency
          ? FadeTransition(opacity: curved, child: child)
          : LiquidGlassVisibility(visibility: vis, child: child);
    }
    final slideY = (1.0 - curved.value) * 96.0;
    final scale = 0.96 + 0.04 * curved.value;
    return Transform.translate(
      offset: Offset(0, slideY),
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomCenter,
        child: reduceTransparency
            ? Opacity(
                opacity: (curved.value * 1.15).clamp(0.0, 1.0),
                child: child,
              )
            : LiquidGlassVisibility(
                visibility: (curved.value * 1.15).clamp(0.0, 1.0),
                child: child,
              ),
      ),
    );
  }
}
