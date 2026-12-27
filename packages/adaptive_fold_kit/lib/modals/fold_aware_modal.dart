import 'dart:math' as math;

import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../adaptive/adaptive_spec.dart';
import '../adaptive/fold_geometry.dart';
import '../adaptive/split_deck_layout.dart';

/// Presents a floating 38pt Apple iOS 26/27 Liquid Glass modal sheet:
/// - **Compact (`< 760pt`)**: fitted bottom-docked [GlassModalSheet.show] with
///   swipe-down grabber and `Material(type: MaterialType.transparency)` so text
///   never shows missing-Material yellow underlines.
/// - **Regular / Desktop (`>= 760pt`)**: centered floating `38pt`
///   [GlassContainer] form sheet (`maxWidth`, tap-scrim to dismiss, keyboard-aware).
/// - **Half-Opened Foldables (Tabletop / Book Pose)**: hinge-safe two-pane
///   [HingeSplitDeckLayout] modal.
///
/// Always wraps the sheet's content in
/// `InheritedGlassSurfaceStyle(surfaceStyle: GlassSurfaceStyle.solid)` so nested
/// inputs, buttons, and toggles inside the sheet render shader-free solid wells
/// (zero glass-on-glass stacking).
Future<T?> showFoldAwareGlassModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  WidgetBuilder? secondaryFoldPaneBuilder,
  FoldPostureGeometry? postureOverride,
  double maxWidth = 408,
  double borderRadius = 38,
  bool dismissible = true,
  bool showDragIndicator = true,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(22, 18, 22, 22),
}) {
  final fold = postureOverride ?? FoldPostureGeometry.of(context);
  final isHalfOpened = fold.isHalfOpened && fold.hingeBounds != null;
  final spec = AdaptiveLayoutSpec.fromSize(
    MediaQuery.sizeOf(context),
    fold: fold,
  );
  final colors = GlassTheme.colorsOf(context);

  if (!isHalfOpened && !spec.centeredModals) {
    return GlassModalSheet.show<T>(
      context: context,
      detent: GlassSheetDetent.fitted,
      mode: dismissible
          ? GlassSheetMode.dismissible
          : GlassSheetMode.persistent,
      isDismissible: dismissible,
      showDragIndicator: showDragIndicator,
      borderRadius: borderRadius,
      horizontalMargin: 12,
      bottomMargin: 12,
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
        return Material(
          type: MaterialType.transparency,
          child: InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: Padding(
              padding: padding.add(EdgeInsets.only(bottom: bottomInset)),
              child: builder(sheetCtx),
            ),
          ),
        );
      },
    );
  }

  final capturedTheme = GlassTheme.capture(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'Dismiss modal',
    barrierColor: colors.scrimBarrier,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, _) {
      final viewInsets = MediaQuery.viewInsetsOf(dialogCtx);
      final maxH = math.max(
        220.0,
        (MediaQuery.sizeOf(dialogCtx).height - viewInsets.bottom) * 0.86,
      );
      final sheetCard = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxH),
          child: GlassContainer(
            shape: LiquidRoundedSuperellipse(borderRadius: borderRadius),
            role: GlassSurfaceRole.sheet,
            useOwnLayer: true,
            child: InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: SingleChildScrollView(
                padding: padding,
                child: builder(dialogCtx),
              ),
            ),
          ),
        ),
      );

      final Widget body;
      if (!isHalfOpened) {
        body = SafeArea(
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedPadding(
              duration: (capturedTheme.glassTheme.reduceMotion ?? false)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + viewInsets.bottom),
              child: sheetCard,
            ),
          ),
        );
      } else {
        final primary = secondaryFoldPaneBuilder != null
            ? Center(child: secondaryFoldPaneBuilder(dialogCtx))
            : const SizedBox.shrink();

        body = SafeArea(
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedPadding(
              duration: (capturedTheme.glassTheme.reduceMotion ?? false)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + viewInsets.bottom),
              child: HingeSplitDeckLayout(
                postureOverride: fold,
                primaryPane: primary,
                secondaryDeck: sheetCard,
              ),
            ),
          ),
        );
      }
      return capturedTheme.wrap(body);
    },
    transitionBuilder: (_, anim, _, child) {
      final curved = GlassDirectedCurveAnimation(parent: anim);
      final reduceTransparency =
          capturedTheme.glassTheme.reduceTransparency ?? false;
      final reduceMotion = capturedTheme.glassTheme.reduceMotion ?? false;
      if (reduceTransparency) {
        return FadeTransition(opacity: curved, child: child);
      }
      if (reduceMotion) {
        return LiquidGlassVisibility(
          visibility: curved.value.clamp(0.0, 1.0),
          child: child,
        );
      }
      return capturedTheme.wrap(
        GlassMaterializeTransition(
          animation: curved,
          scaleFrom: 1.04,
          child: child,
        ),
      );
    },
  );
}
