import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../motion/liquid_morph_physics.dart';
import '../theme/glass_layer.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Placement alignment for anchored morphing menus and popovers.
enum GlassMenuAlignment {
  none,
  topLeft,
  topCenter,
  topRight,
  centerLeft,
  center,
  centerRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

/// Computes a viewport-clamped target platter [Rect] anchored to [triggerRect].
///
/// When [inPlace] is `true` (matching Apple's native iOS 27.2 `UIMenu`), the
/// expanded platter anchors directly over the originating button's corner
/// (`triggerRect.top - 4` downward, `triggerRect.bottom + 4 - height` upward)
/// instead of detaching by [gap].
Rect resolveMorphTargetRect({
  required Rect triggerRect,
  required Size viewportSize,
  required double width,
  required double height,
  required EdgeInsets screenPadding,
  GlassMenuAlignment alignment = GlassMenuAlignment.none,
  bool autoAdjustToScreen = true,
  double gap = 6.0,
  bool inPlace = false,
}) {
  final safeW = math.max(
    64.0,
    math.min(width, viewportSize.width - screenPadding.horizontal),
  );
  final safeH = math.max(
    40.0,
    math.min(height, viewportSize.height - screenPadding.vertical),
  );

  final effectiveAlign = _resolveAlignment(
    triggerRect: triggerRect,
    viewportSize: viewportSize,
    platterWidth: safeW,
    platterHeight: safeH,
    screenPadding: screenPadding,
    requested: alignment,
    autoAdjust: autoAdjustToScreen,
    gap: gap,
    inPlace: inPlace,
  );

  double left;
  double top;

  switch (effectiveAlign) {
    case GlassMenuAlignment.topLeft:
      left = triggerRect.left;
      top = inPlace
          ? triggerRect.bottom + 4 - safeH
          : triggerRect.top - safeH - gap;
    case GlassMenuAlignment.topCenter:
      left = triggerRect.center.dx - safeW / 2;
      top = inPlace
          ? triggerRect.bottom + 4 - safeH
          : triggerRect.top - safeH - gap;
    case GlassMenuAlignment.topRight:
      left = triggerRect.right - safeW;
      top = inPlace
          ? triggerRect.bottom + 4 - safeH
          : triggerRect.top - safeH - gap;
    case GlassMenuAlignment.centerLeft:
      left = triggerRect.left - safeW - gap;
      top = triggerRect.center.dy - safeH / 2;
    case GlassMenuAlignment.center:
      left = triggerRect.center.dx - safeW / 2;
      top = triggerRect.center.dy - safeH / 2;
    case GlassMenuAlignment.centerRight:
      left = triggerRect.right + gap;
      top = triggerRect.center.dy - safeH / 2;
    case GlassMenuAlignment.bottomLeft:
    case GlassMenuAlignment.none:
      left = triggerRect.left;
      top = inPlace ? triggerRect.top - 4 : triggerRect.bottom + gap;
    case GlassMenuAlignment.bottomCenter:
      left = triggerRect.center.dx - safeW / 2;
      top = inPlace ? triggerRect.top - 4 : triggerRect.bottom + gap;
    case GlassMenuAlignment.bottomRight:
      left = triggerRect.right - safeW;
      top = inPlace ? triggerRect.top - 4 : triggerRect.bottom + gap;
  }

  final minLeft = screenPadding.left;
  final maxLeft = math.max(
    minLeft,
    viewportSize.width - screenPadding.right - safeW,
  );
  final minTop = screenPadding.top;
  final maxTop = math.max(
    minTop,
    viewportSize.height - screenPadding.bottom - safeH,
  );

  return Rect.fromLTWH(
    left.clamp(minLeft, maxLeft),
    top.clamp(minTop, maxTop),
    safeW,
    safeH,
  );
}

GlassMenuAlignment _resolveAlignment({
  required Rect triggerRect,
  required Size viewportSize,
  required double platterWidth,
  required double platterHeight,
  required EdgeInsets screenPadding,
  required GlassMenuAlignment requested,
  required bool autoAdjust,
  required double gap,
  required bool inPlace,
}) {
  if (requested != GlassMenuAlignment.none && !autoAdjust) return requested;

  final spaceBelow = inPlace
      ? viewportSize.height - screenPadding.bottom - (triggerRect.top - 4)
      : viewportSize.height - screenPadding.bottom - triggerRect.bottom - gap;
  final spaceAbove = inPlace
      ? (triggerRect.bottom + 4) - screenPadding.top
      : triggerRect.top - screenPadding.top - gap;
  final spaceRight =
      viewportSize.width - screenPadding.right - triggerRect.left;
  final spaceLeft = triggerRect.right - screenPadding.left;

  if (requested == GlassMenuAlignment.none) {
    final openBelow = spaceBelow >= platterHeight || spaceBelow >= spaceAbove;
    final alignLeft = spaceRight >= platterWidth || spaceRight >= spaceLeft;
    if (openBelow) {
      return alignLeft
          ? GlassMenuAlignment.bottomLeft
          : GlassMenuAlignment.bottomRight;
    }
    return alignLeft ? GlassMenuAlignment.topLeft : GlassMenuAlignment.topRight;
  }

  return switch (requested) {
    GlassMenuAlignment.bottomLeft
        when spaceBelow < platterHeight && spaceAbove > spaceBelow =>
      spaceRight >= platterWidth
          ? GlassMenuAlignment.topLeft
          : GlassMenuAlignment.topRight,
    GlassMenuAlignment.bottomLeft
        when spaceRight < platterWidth && spaceLeft > spaceRight =>
      GlassMenuAlignment.bottomRight,
    GlassMenuAlignment.bottomRight
        when spaceBelow < platterHeight && spaceAbove > spaceBelow =>
      spaceLeft >= platterWidth
          ? GlassMenuAlignment.topRight
          : GlassMenuAlignment.topLeft,
    GlassMenuAlignment.bottomRight
        when spaceLeft < platterWidth && spaceRight > spaceLeft =>
      GlassMenuAlignment.bottomLeft,
    GlassMenuAlignment.bottomCenter
        when spaceBelow < platterHeight && spaceAbove > spaceBelow =>
      GlassMenuAlignment.topCenter,
    GlassMenuAlignment.topLeft
        when spaceAbove < platterHeight && spaceBelow > spaceAbove =>
      spaceRight >= platterWidth
          ? GlassMenuAlignment.bottomLeft
          : GlassMenuAlignment.bottomRight,
    GlassMenuAlignment.topRight
        when spaceAbove < platterHeight && spaceBelow > spaceAbove =>
      spaceLeft >= platterWidth
          ? GlassMenuAlignment.bottomRight
          : GlassMenuAlignment.bottomLeft,
    GlassMenuAlignment.topCenter
        when spaceAbove < platterHeight && spaceBelow > spaceAbove =>
      GlassMenuAlignment.bottomCenter,
    _ => requested,
  };
}

/// Shared dual-blob SDF metaball morph overlay painted inside a single
/// [GlassLayer] + [LiquidGlassBlendGroup], degrading cleanly to an opaque
/// shader-free surface when Reduce Transparency is active.
class GlassMorphOverlayFrame extends StatelessWidget {
  const GlassMorphOverlayFrame({
    super.key,
    required this.morphController,
    required this.triggerRect,
    required this.targetRect,
    required this.targetBorderRadius,
    required this.onDismiss,
    required this.child,
    this.showDismissBarrier = true,
    this.barrierColor = const Color(0x01000000),
    this.morphFromZero = false,
    this.inPlace = false,
    this.triggerIcon,
    this.triggerPlaceholder,
    this.semanticLabel,
    this.role = GlassSurfaceRole.popover,
    this.contentClipBehavior = Clip.antiAlias,
    this.fitContentHeight = false,
    this.contentMaxHeight,
  });

  final GlassMorphController morphController;
  final Rect triggerRect;
  final Rect targetRect;
  final double targetBorderRadius;
  final VoidCallback onDismiss;
  final Widget child;
  final bool showDismissBarrier;
  final Color barrierColor;
  final bool morphFromZero;
  final bool inPlace;
  final Widget? triggerIcon;
  final Widget? triggerPlaceholder;
  final String? semanticLabel;
  final GlassSurfaceRole role;
  final Clip contentClipBehavior;
  final bool fitContentHeight;
  final double? contentMaxHeight;

  @override
  Widget build(BuildContext context) {
    final brightness = GlassTheme.brightnessOf(context);
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    final spec = GlassPresets.resolve(
      brightness: brightness,
      profile: theme.profile,
      role: role,
      tintAmount: theme.tintAmount,
      highContrast: highContrast,
    );

    final effectiveTriggerRect = morphFromZero
        ? Rect.fromCenter(center: triggerRect.center, width: 12, height: 12)
        : triggerRect;
    final triggerRadius =
        math.min(effectiveTriggerRect.width, effectiveTriggerRect.height) / 2.0;

    final finalDx = targetRect.center.dx - effectiveTriggerRect.center.dx;
    final finalDy = targetRect.center.dy - effectiveTriggerRect.center.dy;
    final scaleDelta = LiquidMorphPhysics.computeScaleDelta(
      sourceSize: effectiveTriggerRect.size,
      targetSize: targetRect.size,
    );

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onDismiss},
      child: Focus(
        autofocus: true,
        child: AnimatedBuilder(
          animation: morphController,
          builder: (context, _) {
            final activeBarrier =
                showDismissBarrier && !morphController.isClosing;
            final safeTargetW = math.max(8.0, targetRect.width);
            final safeTargetH = math.max(8.0, targetRect.height);
            final effectiveMaxH = math.max(
              safeTargetH,
              contentMaxHeight ?? safeTargetH,
            );

            final Widget platter;
            if (inPlace) {
              platter = _InPlaceMorphPlatter(
                morphController: morphController,
                effectiveTriggerRect: effectiveTriggerRect,
                triggerRadius: triggerRadius,
                targetRect: targetRect,
                safeTargetW: safeTargetW,
                safeTargetH: safeTargetH,
                effectiveMaxH: effectiveMaxH,
                targetBorderRadius: targetBorderRadius,
                spec: spec,
                role: role,
                baseTextStyle: baseTextStyle,
                reduceTransparency: reduceTransparency,
                showDismissBarrier: activeBarrier,
                onDismiss: onDismiss,
                triggerIcon: triggerIcon,
                triggerPlaceholder: triggerPlaceholder,
                semanticLabel: semanticLabel,
                contentClipBehavior: contentClipBehavior,
                fitContentHeight: fitContentHeight,
                child: child,
              );
            } else {
              final state = morphController.computeState(
                finalDx: finalDx,
                finalDy: finalDy,
                scaleDelta: scaleDelta,
              );

              platter = _DetachedMetaballPlatter(
                morphController: morphController,
                state: state,
                effectiveTriggerRect: effectiveTriggerRect,
                triggerRadius: triggerRadius,
                targetRect: targetRect,
                safeTargetW: safeTargetW,
                safeTargetH: safeTargetH,
                effectiveMaxH: effectiveMaxH,
                targetBorderRadius: targetBorderRadius,
                spec: spec,
                role: role,
                baseTextStyle: baseTextStyle,
                reduceTransparency: reduceTransparency,
                morphFromZero: morphFromZero,
                showDismissBarrier: activeBarrier,
                onDismiss: onDismiss,
                semanticLabel: semanticLabel,
                contentClipBehavior: contentClipBehavior,
                fitContentHeight: fitContentHeight,
                child: child,
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                if (activeBarrier)
                  Positioned.fill(child: ColoredBox(color: barrierColor)),
                platter,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InPlaceMorphPlatter extends StatelessWidget {
  const _InPlaceMorphPlatter({
    required this.morphController,
    required this.effectiveTriggerRect,
    required this.triggerRadius,
    required this.targetRect,
    required this.safeTargetW,
    required this.safeTargetH,
    required this.effectiveMaxH,
    required this.targetBorderRadius,
    required this.spec,
    required this.role,
    required this.baseTextStyle,
    required this.reduceTransparency,
    required this.showDismissBarrier,
    required this.onDismiss,
    required this.triggerIcon,
    required this.triggerPlaceholder,
    required this.semanticLabel,
    required this.contentClipBehavior,
    required this.fitContentHeight,
    required this.child,
  });

  final GlassMorphController morphController;
  final Rect effectiveTriggerRect;
  final double triggerRadius;
  final Rect targetRect;
  final double safeTargetW;
  final double safeTargetH;
  final double effectiveMaxH;
  final double targetBorderRadius;
  final GlassStyleSpec spec;
  final GlassSurfaceRole role;
  final TextStyle baseTextStyle;
  final bool reduceTransparency;
  final bool showDismissBarrier;
  final VoidCallback onDismiss;
  final Widget? triggerIcon;
  final Widget? triggerPlaceholder;
  final String? semanticLabel;
  final Clip contentClipBehavior;
  final bool fitContentHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rawT = morphController.value;
    final t = rawT.clamp(0.0, 1.08);
    final tUnit = rawT.clamp(0.0, 1.0);
    final left = ui.lerpDouble(effectiveTriggerRect.left, targetRect.left, t)!;
    final top = ui.lerpDouble(effectiveTriggerRect.top, targetRect.top, t)!;
    final right = ui.lerpDouble(
      effectiveTriggerRect.right,
      targetRect.right,
      t,
    )!;
    final bottom = ui.lerpDouble(
      effectiveTriggerRect.bottom,
      targetRect.bottom,
      t,
    )!;
    final rectW = math.max(8.0, right - left);
    final rectH = math.max(8.0, bottom - top);
    final platterRect = Rect.fromLTWH(left, top, rectW, rectH);
    final maxRadius = math.min(rectW, rectH) / 2.0;
    final platterRadius = math.min(
      maxRadius,
      ui.lerpDouble(triggerRadius, targetBorderRadius, tUnit)!,
    );

    final ax =
        ((effectiveTriggerRect.center.dx - targetRect.left) /
                    safeTargetW *
                    2.0 -
                1.0)
            .clamp(-1.0, 1.0);
    final ay =
        ((effectiveTriggerRect.center.dy - targetRect.top) / safeTargetH * 2.0 -
                1.0)
            .clamp(-1.0, 1.0);
    final cornerAlignment = Alignment(
      ax >= 0 ? 1.0 : -1.0,
      ay >= 0 ? 1.0 : -1.0,
    );

    final contentOpacity = morphController.isClosing
        ? ((tUnit - 0.24) / 0.56).clamp(0.0, 1.0)
        : ((tUnit - 0.10) / 0.44).clamp(0.0, 1.0);
    final contentScale = (rectW / safeTargetW).clamp(0.45, 1.0);
    final blurSigma = morphController.isClosing
        ? ui.lerpDouble(6.0, 0.0, tUnit)!
        : ui.lerpDouble(5.0, 0.0, (tUnit / 0.52).clamp(0.0, 1.0))!;

    final iconOpacity = morphController.isClosing
        ? (1.0 - (tUnit / 0.30)).clamp(0.0, 1.0)
        : (1.0 - (tUnit / 0.24)).clamp(0.0, 1.0);
    final iconScale = ui.lerpDouble(1.0, 0.72, (tUnit / 0.30).clamp(0.0, 1.0))!;

    final innerContent = _MorphContentFrame(
      baseTextStyle: baseTextStyle,
      alignment: cornerAlignment,
      safeTargetW: safeTargetW,
      safeTargetH: safeTargetH,
      effectiveMaxH: effectiveMaxH,
      fitContentHeight: fitContentHeight,
      contentScale: contentScale,
      blurSigma: reduceTransparency ? 0.0 : blurSigma,
      opacity: contentOpacity,
      child: child,
    );

    final Widget? morphStartWidget = triggerPlaceholder ?? triggerIcon;
    final Widget platterBody = (morphStartWidget != null && iconOpacity > 0.01)
        ? Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              innerContent,
              Positioned(
                left: effectiveTriggerRect.left - platterRect.left,
                top: effectiveTriggerRect.top - platterRect.top,
                width: effectiveTriggerRect.width,
                height: effectiveTriggerRect.height,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: iconOpacity,
                    child: Transform.scale(
                      scale: iconScale,
                      child: DefaultTextStyle(
                        style: baseTextStyle,
                        child: Center(child: morphStartWidget),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : innerContent;

    final stack = Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (showDismissBarrier && !morphController.isClosing)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: const SizedBox.expand(),
            ),
          ),
        Positioned(
          left: platterRect.left,
          top: platterRect.top,
          width: platterRect.width,
          height: platterRect.height,
          child: IgnorePointer(
            ignoring: morphController.isClosing,
            child: _MorphPlatterSurface(
              shape: LiquidRoundedSuperellipse(borderRadius: platterRadius),
              spec: spec,
              reduceTransparency: reduceTransparency,
              opacity: reduceTransparency ? tUnit : 1.0,
              semanticLabel: semanticLabel,
              contentClipBehavior: contentClipBehavior,
              child: platterBody,
            ),
          ),
        ),
      ],
    );

    if (reduceTransparency) return stack;
    return GlassLayer(role: role, blendAmount: 0.0, child: stack);
  }
}

class _DetachedMetaballPlatter extends StatelessWidget {
  const _DetachedMetaballPlatter({
    required this.morphController,
    required this.state,
    required this.effectiveTriggerRect,
    required this.triggerRadius,
    required this.targetRect,
    required this.safeTargetW,
    required this.safeTargetH,
    required this.effectiveMaxH,
    required this.targetBorderRadius,
    required this.spec,
    required this.role,
    required this.baseTextStyle,
    required this.reduceTransparency,
    required this.morphFromZero,
    required this.showDismissBarrier,
    required this.onDismiss,
    required this.semanticLabel,
    required this.contentClipBehavior,
    required this.fitContentHeight,
    required this.child,
  });

  final GlassMorphController morphController;
  final LiquidMorphState state;
  final Rect effectiveTriggerRect;
  final double triggerRadius;
  final Rect targetRect;
  final double safeTargetW;
  final double safeTargetH;
  final double effectiveMaxH;
  final double targetBorderRadius;
  final GlassStyleSpec spec;
  final GlassSurfaceRole role;
  final TextStyle baseTextStyle;
  final bool reduceTransparency;
  final bool morphFromZero;
  final bool showDismissBarrier;
  final VoidCallback onDismiss;
  final String? semanticLabel;
  final Clip contentClipBehavior;
  final bool fitContentHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safeAnchorScale = math.max(0.02, state.anchorScale);
    final safeContainerScale = math.max(0.02, state.containerScale);
    final anchorVis = morphFromZero
        ? 0.0
        : (state.anchorScale * (morphController.isClosing ? 0.92 : 1.0)).clamp(
            0.0,
            1.0,
          );
    final anchorW = math.max(8.0, effectiveTriggerRect.width * safeAnchorScale);
    final anchorH = math.max(
      8.0,
      effectiveTriggerRect.height * safeAnchorScale,
    );
    final anchorLeft =
        effectiveTriggerRect.center.dx + state.pushDx - anchorW / 2;
    final anchorTop =
        effectiveTriggerRect.center.dy + state.pushDy - anchorH / 2;
    final anchorRadius = math.min(anchorW, anchorH) / 2;

    final Rect platterRect;
    final double platterRadius;
    if (morphController.isClosing) {
      final rawClosing = LiquidMorphPhysics.computeClosingPlatterRect(
        pivot: effectiveTriggerRect.center,
        restingRect: targetRect,
        platterScale: state.platterScale,
        maxHeight: LiquidMorphPhysics.computeCloseHeightEnvelope(
          coreHeight: effectiveTriggerRect.height,
          rawValue: morphController.value,
          restingHeight: safeTargetH,
        ),
      );
      platterRect = Rect.fromCenter(
        center: rawClosing.center,
        width: math.max(8.0, rawClosing.width),
        height: math.max(8.0, rawClosing.height),
      );
      platterRadius = LiquidMorphPhysics.computeCloseCornerRadius(
        currentSize: platterRect.size,
        restingSize: Size(safeTargetW, safeTargetH),
        targetRadius: targetBorderRadius,
        sizeProgress: morphController.value,
      );
    } else {
      final s = state.sizeT.clamp(0.0, 1.08);
      final w = math.max(
        8.0,
        ui.lerpDouble(effectiveTriggerRect.width, safeTargetW, s)!,
      );
      final h = math.max(
        8.0,
        ui.lerpDouble(effectiveTriggerRect.height, safeTargetH, s)!,
      );
      platterRect = Rect.fromCenter(
        center: Offset(
          effectiveTriggerRect.center.dx + state.currentDx,
          effectiveTriggerRect.center.dy + state.currentDy,
        ),
        width: math.max(8.0, w * safeContainerScale),
        height: math.max(8.0, h * safeContainerScale),
      );
      platterRadius = LiquidMorphPhysics.computeCornerRadius(
        currentSize: platterRect.size,
        triggerRadius: triggerRadius,
        targetRadius: targetBorderRadius,
        progress: s,
      );
    }

    final innerContent = _MorphContentFrame(
      baseTextStyle: baseTextStyle,
      alignment: Alignment.topCenter,
      safeTargetW: safeTargetW,
      safeTargetH: safeTargetH,
      effectiveMaxH: effectiveMaxH,
      fitContentHeight: fitContentHeight,
      contentScale: 1.0,
      blurSigma: reduceTransparency ? 0.0 : state.contentBlurSigma,
      opacity: state.contentOpacity.clamp(0.0, 1.0),
      child: child,
    );

    final platterShape = LiquidRoundedSuperellipse(borderRadius: platterRadius);
    final platterVis = state.platterOpacity.clamp(0.0, 1.0);

    if (reduceTransparency) {
      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (showDismissBarrier && !morphController.isClosing)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onDismiss,
                child: const SizedBox.expand(),
              ),
            ),
          if (state.isPlatterActive)
            Positioned(
              left: platterRect.left,
              top: platterRect.top,
              width: platterRect.width,
              height: platterRect.height,
              child: IgnorePointer(
                ignoring: morphController.isClosing,
                child: _MorphPlatterSurface(
                  shape: platterShape,
                  spec: spec,
                  reduceTransparency: true,
                  opacity: platterVis,
                  semanticLabel: semanticLabel,
                  contentClipBehavior: contentClipBehavior,
                  child: innerContent,
                ),
              ),
            ),
        ],
      );
    }

    final blendAmount = morphController.isClosing
        ? LiquidMorphPhysics.computeCloseBlend(rawValue: morphController.value)
        : state.blend;

    return GlassLayer(
      role: role,
      blendAmount: 0.0,
      child: LiquidGlassBlendGroup(
        blend: blendAmount,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            if (showDismissBarrier && !morphController.isClosing)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDismiss,
                  child: const SizedBox.expand(),
                ),
              ),
            if (anchorVis > 0.01)
              Positioned(
                left: anchorLeft,
                top: anchorTop,
                width: anchorW,
                height: anchorH,
                child: IgnorePointer(
                  child: LiquidGlassVisibility(
                    visibility: anchorVis,
                    child: LiquidGlass.grouped(
                      shape: LiquidRoundedSuperellipse(
                        borderRadius: anchorRadius,
                      ),
                      appearance: spec.appearance,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            if (state.isPlatterActive)
              Positioned(
                left: platterRect.left,
                top: platterRect.top,
                width: platterRect.width,
                height: platterRect.height,
                child: IgnorePointer(
                  ignoring: morphController.isClosing,
                  child: _MorphPlatterSurface(
                    shape: platterShape,
                    spec: spec,
                    reduceTransparency: false,
                    opacity: platterVis,
                    semanticLabel: semanticLabel,
                    contentClipBehavior: contentClipBehavior,
                    child: innerContent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MorphPlatterSurface extends StatelessWidget {
  const _MorphPlatterSurface({
    required this.shape,
    required this.spec,
    required this.reduceTransparency,
    required this.opacity,
    required this.semanticLabel,
    required this.contentClipBehavior,
    required this.child,
  });

  final LiquidShape shape;
  final GlassStyleSpec spec;
  final bool reduceTransparency;
  final double opacity;
  final String? semanticLabel;
  final Clip contentClipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget surface;
    if (reduceTransparency) {
      final clipped = contentClipBehavior == Clip.none
          ? child
          : ClipPath(
              clipBehavior: contentClipBehavior,
              clipper: ShapeBorderClipper(shape: shape),
              child: child,
            );
      surface = Opacity(
        opacity: opacity,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape.copyWith(
              side: BorderSide(
                color: spec.borderColor,
                width: spec.borderWidth,
              ),
            ),
            color: spec.opaqueFillColor,
            shadows: spec.shadows,
          ),
          child: clipped,
        ),
      );
    } else {
      final glass = LiquidGlass.grouped(
        shape: shape,
        appearance: spec.appearance,
        shadows: spec.shadows,
        clipBehavior: contentClipBehavior,
        child: child,
      );
      surface = opacity < 0.999
          ? LiquidGlassVisibility(visibility: opacity, child: glass)
          : glass;
    }

    return Semantics(container: true, label: semanticLabel, child: surface);
  }
}

class _MorphContentFrame extends StatelessWidget {
  const _MorphContentFrame({
    required this.baseTextStyle,
    required this.alignment,
    required this.safeTargetW,
    required this.safeTargetH,
    required this.effectiveMaxH,
    required this.fitContentHeight,
    required this.contentScale,
    required this.blurSigma,
    required this.opacity,
    required this.child,
  });

  final TextStyle baseTextStyle;
  final Alignment alignment;
  final double safeTargetW;
  final double safeTargetH;
  final double effectiveMaxH;
  final bool fitContentHeight;
  final double contentScale;
  final double blurSigma;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget content = fitContentHeight
        ? ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: safeTargetW,
              maxWidth: safeTargetW,
              maxHeight: effectiveMaxH,
            ),
            child: child,
          )
        : SizedBox(width: safeTargetW, height: safeTargetH, child: child);

    if (contentScale != 1.0) {
      content = Transform.scale(
        scale: contentScale,
        alignment: alignment,
        child: content,
      );
    }

    content = InheritedGlassSurfaceStyle(
      surfaceStyle: GlassSurfaceStyle.solid,
      child: DefaultTextStyle(
        style: baseTextStyle,
        child: OverflowBox(
          alignment: alignment,
          minWidth: safeTargetW,
          maxWidth: safeTargetW,
          minHeight: 0,
          maxHeight: fitContentHeight ? effectiveMaxH : safeTargetH,
          child: content,
        ),
      ),
    );

    if (blurSigma > 0.08) {
      content = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: content,
      );
    }
    if (opacity < 0.999) {
      content = Opacity(opacity: opacity, child: content);
    }
    return content;
  }
}
