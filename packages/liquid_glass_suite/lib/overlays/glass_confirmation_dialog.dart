import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../motion/glass_materialize.dart';
import '../motion/liquid_morph_physics.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_colors.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';
import 'glass_anchored_overlay.dart';
import 'glass_menu_items.dart';
import 'glass_morph_overlay.dart';

/// Action descriptor for [showGlassConfirmationDialog].
class GlassConfirmationDialogAction {
  const GlassConfirmationDialogAction({
    required this.label,
    this.icon,
    this.isDestructive = false,
    required this.onPressed,
  });

  final String label;
  final Widget? icon;
  final bool isDestructive;
  final VoidCallback onPressed;
}

/// Shows an iOS 27.2 confirmation menu/sheet:
/// - When [morphFromRect] is provided, morphs directly from that rect via the
///   dual-blob SDF metaball overlay engine clamped inside the viewport.
/// - Otherwise presents a materialized floating action sheet with a Cancel pill.
Future<void> showGlassConfirmationDialog({
  required BuildContext context,
  String? title,
  String? message,
  Rect? morphFromRect,
  required List<GlassConfirmationDialogAction> actions,
  bool barrierDismissible = true,
  String cancelLabel = 'Cancel',
}) {
  if (morphFromRect != null) {
    return _showMorphedConfirmationMenu(
      context: context,
      title: title,
      message: message,
      morphFromRect: morphFromRect,
      actions: actions,
      barrierDismissible: barrierDismissible,
    );
  }

  final capturedTheme = GlassTheme.capture(context);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss confirmation',
    barrierColor: capturedTheme.brightness == Brightness.dark
        ? const Color(0x6B000000)
        : const Color(0x3D000000),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialogCtx, _, _) => capturedTheme.wrap(
      SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: _ConfirmationPlatter(
              title: title,
              message: message,
              actions: actions,
              cancelLabel: cancelLabel,
              onDismiss: () => Navigator.of(dialogCtx).maybePop(),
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
          alignment: Alignment.bottomCenter,
          scaleFrom: 1.06,
          child: child,
        ),
      );
    },
  );
}

Future<void> _showMorphedConfirmationMenu({
  required BuildContext context,
  String? title,
  String? message,
  required Rect morphFromRect,
  required List<GlassConfirmationDialogAction> actions,
  required bool barrierDismissible,
}) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  if (overlayBox == null || !overlayBox.hasSize) return;

  final capturedTheme = GlassTheme.capture(context);
  final session = GlassAnchoredOverlaySession();
  final completer = Completer<void>();
  var finished = false;
  void finish() {
    if (finished) return;
    finished = true;
    session.dispose();
    if (!completer.isCompleted) completer.complete();
  }

  session.insert(
    overlay: overlay,
    builder: (ctx) => capturedTheme.wrap(
      _MorphedConfirmationOverlayHost(
        title: title,
        message: message,
        morphFromRect: morphFromRect,
        viewportSize: overlayBox.size,
        actions: actions,
        barrierDismissible: barrierDismissible,
        onRemoved: finish,
      ),
    ),
  );
  return completer.future;
}

class _MorphedConfirmationOverlayHost extends StatefulWidget {
  const _MorphedConfirmationOverlayHost({
    this.title,
    this.message,
    required this.morphFromRect,
    required this.viewportSize,
    required this.actions,
    required this.barrierDismissible,
    required this.onRemoved,
  });

  final String? title;
  final String? message;
  final Rect morphFromRect;
  final Size viewportSize;
  final List<GlassConfirmationDialogAction> actions;
  final bool barrierDismissible;
  final VoidCallback onRemoved;

  @override
  State<_MorphedConfirmationOverlayHost> createState() =>
      _MorphedConfirmationOverlayHostState();
}

class _MorphedConfirmationOverlayHostState
    extends State<_MorphedConfirmationOverlayHost>
    with SingleTickerProviderStateMixin {
  late final GlassMorphController _morph = GlassMorphController(vsync: this)
    ..recoilHalfTravelPx = LiquidMorphPhysics.menuRecoilHalfTravelPx;
  late final Rect _targetRect;
  bool _closing = false;
  bool _removedNotified = false;

  @override
  void initState() {
    super.initState();
    final headerH =
        (widget.title != null ? 28.0 : 0.0) +
        (widget.message != null ? 24.0 : 0.0) +
        ((widget.title != null || widget.message != null) ? 8.0 : 0.0);
    final estH = headerH + widget.actions.length * 44.0 + 18.0;
    _targetRect = resolveMorphTargetRect(
      triggerRect: widget.morphFromRect,
      viewportSize: widget.viewportSize,
      width: 224,
      height: estH,
      screenPadding: const EdgeInsets.all(14),
      autoAdjustToScreen: true,
    );
    _morph.addListener(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
      _morph.open();
    });
  }

  @override
  void dispose() {
    _morph.removeListener(_onTick);
    _morph.dispose();
    _notifyRemoved();
    super.dispose();
  }

  void _notifyRemoved() {
    if (_removedNotified) return;
    _removedNotified = true;
    widget.onRemoved();
  }

  void _onTick() {
    if (_closing && !_morph.isShowing) {
      _notifyRemoved();
    }
  }

  void _dismiss([VoidCallback? action]) {
    if (_closing) return;
    _closing = true;
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _morph.close();
    action?.call();
    if (!_morph.isShowing) {
      _notifyRemoved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return GlassMorphOverlayFrame(
      morphController: _morph,
      triggerRect: widget.morphFromRect,
      targetRect: _targetRect,
      targetBorderRadius: 26,
      onDismiss: widget.barrierDismissible ? _dismiss : () {},
      showDismissBarrier: widget.barrierDismissible,
      morphFromZero: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.title != null || widget.message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.title != null)
                      Text(
                        widget.title!,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: colors.labelPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    if (widget.message != null)
                      Text(
                        widget.message!,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.labelSecondary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                  ],
                ),
              ),
            for (final action in widget.actions)
              _buildConfirmationActionRow(
                action,
                colors: colors,
                onTap: () => _dismiss(action.onPressed),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmationPlatter extends StatelessWidget {
  const _ConfirmationPlatter({
    this.title,
    this.message,
    required this.actions,
    required this.cancelLabel,
    required this.onDismiss,
  });

  final String? title;
  final String? message;
  final List<GlassConfirmationDialogAction> actions;
  final String cancelLabel;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    const platterShape = LiquidRoundedSuperellipse(borderRadius: 34);

    final inner = InheritedGlassSurfaceStyle(
      surfaceStyle: GlassSurfaceStyle.solid,
      child: DefaultTextStyle(
        style: baseTextStyle,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null || message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                  child: Column(
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.labelPrimary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      if (message != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.labelSecondary,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              for (final action in actions)
                _buildConfirmationActionRow(
                  action,
                  colors: colors,
                  onTap: () {
                    onDismiss();
                    action.onPressed();
                  },
                ),
              const SizedBox(height: 8),
              GlassButton(
                label: cancelLabel,
                height: 44,
                width: double.infinity,
                shape: const LiquidRoundedSuperellipse(borderRadius: 22),
                surfaceStyle: GlassSurfaceStyle.solid,
                onTap: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onDismiss},
      child: GlassContainer(
        constraints: const BoxConstraints(maxWidth: 360),
        shape: platterShape,
        role: GlassSurfaceRole.dialog,
        surfaceStyle: GlassSurfaceStyle.glass,
        useOwnLayer: true,
        clipBehavior: Clip.antiAlias,
        child: inner,
      ),
    );
  }
}

Widget _buildConfirmationActionRow(
  GlassConfirmationDialogAction action, {
  required GlassColors colors,
  required VoidCallback onTap,
}) {
  final fg = action.isDestructive ? colors.destructive : colors.labelPrimary;
  return GlassActionRow(
    leading: action.icon != null
        ? Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconTheme.merge(
              data: IconThemeData(size: 17, color: fg),
              child: action.icon!,
            ),
          )
        : null,
    isDestructive: action.isDestructive,
    onTap: onTap,
    child: Text(
      action.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
    ),
  );
}
