import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../motion/glass_materialize.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

export 'glass_confirmation_dialog.dart'
    show GlassConfirmationDialogAction, showGlassConfirmationDialog;

/// Button descriptor for [GlassDialog].
class GlassDialogAction {
  const GlassDialogAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
    this.tintColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDestructive;
  final Color? tintColor;
}

/// Materialized floating `38pt` Apple iOS 27.2 Liquid Glass alert dialog.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    this.title,
    this.message,
    this.content,
    required this.actions,
    this.maxWidth = 320,
    this.borderRadius = 38,
  });

  final String? title;
  final String? message;
  final Widget? content;
  final List<GlassDialogAction> actions;
  final double maxWidth;
  final double borderRadius;

  /// Presents a materialized floating Liquid Glass alert dialog.
  static Future<T?> show<T>({
    required BuildContext context,
    String? title,
    String? message,
    Widget? content,
    required List<GlassDialogAction> actions,
    bool barrierDismissible = true,
    double maxWidth = 320,
    double borderRadius = 38,
    Color? barrierColor,
    bool useRootNavigator = true,
  }) {
    final capturedTheme = GlassTheme.capture(context);
    final isDark = capturedTheme.brightness == Brightness.dark;
    final effectiveBarrier =
        barrierColor ??
        (isDark ? const Color(0x6B000000) : const Color(0x3D000000));

    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'Dismiss dialog',
      barrierColor: effectiveBarrier,
      useRootNavigator: useRootNavigator,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogCtx, _, _) => capturedTheme.wrap(
        SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.viewInsetsOf(dialogCtx).bottom,
              ),
              child: GlassDialog(
                title: title,
                message: message,
                content: content,
                actions: actions,
                maxWidth: maxWidth,
                borderRadius: borderRadius,
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = GlassDirectedCurveAnimation(parent: anim);
        final reduceTransparency =
            capturedTheme.glassTheme.reduceTransparency ?? false;
        if (reduceTransparency) {
          return FadeTransition(opacity: curved, child: child);
        }
        return capturedTheme.wrap(
          GlassMaterializeTransition(
            animation: curved,
            scaleFrom: 1.08,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final colors = GlassTheme.colorsOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    final stacked = actions.length > 2;
    final buttonRadius = math.max(18.0, borderRadius - 16.0);
    final buttonShape = LiquidRoundedSuperellipse(borderRadius: buttonRadius);
    final dialogShape = LiquidRoundedSuperellipse(borderRadius: borderRadius);

    Widget buildActionButton(GlassDialogAction action) {
      final isProminent = action.isPrimary || action.isDestructive;
      final Color? tint = action.isDestructive
          ? colors.destructive
          : (action.isPrimary ? (action.tintColor ?? theme.accentColor) : null);

      return GlassButton(
        label: action.label,
        height: 44,
        width: double.infinity,
        shape: buttonShape,
        style: isProminent
            ? GlassButtonStyle.prominent
            : GlassButtonStyle.filled,
        tintColor: tint,
        surfaceStyle: GlassSurfaceStyle.solid,
        onTap: action.onPressed,
      );
    }

    final inner = InheritedGlassSurfaceStyle(
      surfaceStyle: GlassSurfaceStyle.solid,
      child: DefaultTextStyle(
        style: baseTextStyle,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                      color: colors.labelPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: colors.labelSecondary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ?content,
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 18),
                if (stacked)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        buildActionButton(actions[i]),
                      ],
                    ],
                  )
                else
                  Row(
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: buildActionButton(actions[i])),
                      ],
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );

    return GlassContainer(
      constraints: BoxConstraints(maxWidth: maxWidth),
      shape: dialogShape,
      role: GlassSurfaceRole.dialog,
      surfaceStyle: GlassSurfaceStyle.glass,
      useOwnLayer: true,
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}
