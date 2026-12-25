import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../feedback/glass_feedback.dart';
import '../motion/liquid_morph_physics.dart';
import '../theme/glass_layer.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';
import 'glass_anchored_overlay.dart';
import 'glass_morph_overlay.dart';

/// Descriptor for one action inside a [GlassContextMenu].
class GlassContextMenuAction {
  const GlassContextMenuAction({
    required this.child,
    this.icon,
    this.isDestructive = false,
    required this.onPressed,
  });

  /// Action label widget.
  final Widget child;

  /// Optional leading icon widget.
  final Widget? icon;

  /// Renders the action in destructive system red.
  final bool isDestructive;

  /// Callback executed after the context menu dismisses.
  final VoidCallback onPressed;
}

/// Long-press (and desktop secondary-click) context menu that lifts the item
/// preview over a soft blurred scrim and morphs a Liquid Glass action card
/// beside it.
class GlassContextMenu extends StatefulWidget {
  const GlassContextMenu({
    super.key,
    required this.child,
    required this.actions,
    this.menuWidth = 216,
    this.onOpen,
    this.onClose,
  });

  /// Target widget lifted on long-press or secondary tap.
  final Widget child;

  /// Actions shown in the floating glass card.
  final List<GlassContextMenuAction> actions;

  /// Width of the floating action card.
  final double menuWidth;

  /// Called when the context menu opens.
  final VoidCallback? onOpen;

  /// Called when the context menu closes.
  final VoidCallback? onClose;

  @override
  State<GlassContextMenu> createState() => _GlassContextMenuState();
}

class _GlassContextMenuState extends State<GlassContextMenu>
    with SingleTickerProviderStateMixin {
  final GlobalKey _anchorKey = GlobalKey();
  final GlassAnchoredOverlaySession _overlay = GlassAnchoredOverlaySession();
  late final GlassMorphController _morph = GlassMorphController(vsync: this);

  bool _isOpen = false;
  Rect _anchorRect = Rect.zero;
  Rect _menuRect = Rect.zero;

  @override
  void initState() {
    super.initState();
    _morph.addListener(_onMorphTick);
  }

  @override
  void dispose() {
    _overlay.dispose();
    _morph.removeListener(_onMorphTick);
    _morph.dispose();
    super.dispose();
  }

  void _onMorphTick() {
    if (_morph.isClosing && !_morph.isShowing && _overlay.isAttached) {
      _overlay.remove();
      if (mounted) setState(() {});
    }
  }

  void _open({Offset? pointerGlobal}) {
    if (widget.actions.isEmpty) return;
    final anchor = GlassAnchoredOverlaySession.measureAnchor(
      context: context,
      triggerKey: _anchorKey,
      useRootOverlay: true,
    );
    if (anchor == null) return;

    _anchorRect = anchor.triggerRect;
    final screenPadding =
        MediaQuery.paddingOf(context) + const EdgeInsets.all(14);
    final estHeight = widget.actions.length * 44.0 + 16.0;
    final anchorForMenu = pointerGlobal != null
        ? Rect.fromCenter(center: pointerGlobal, width: 8, height: 8)
        : _anchorRect;

    _menuRect = resolveMorphTargetRect(
      triggerRect: anchorForMenu,
      viewportSize: anchor.viewportSize,
      width: widget.menuWidth,
      height: estHeight,
      screenPadding: screenPadding,
      autoAdjustToScreen: true,
      gap: 10.0,
    );

    GlassTheme.feedbackOf(context).trigger(GlassFeedbackKind.impactMedium);
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _isOpen = true;
    _overlay.insert(overlay: anchor.overlay, builder: _buildOverlay);
    _morph.open();
    widget.onOpen?.call();
    if (mounted) setState(() {});
  }

  void _close([VoidCallback? after]) {
    if (!_isOpen && !_overlay.isAttached) return;
    _isOpen = false;
    _morph.setDisableAnimations(GlassTheme.reduceMotionOf(context));
    _morph.close();
    if (!_morph.isShowing) {
      _overlay.remove();
    }
    widget.onClose?.call();
    after?.call();
    if (mounted) setState(() {});
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final brightness = GlassTheme.brightnessOf(context);
    final isDark = brightness == Brightness.dark;
    final theme = GlassTheme.of(context);
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final highContrast = GlassTheme.highContrastOf(context);
    final baseTextStyle = GlassTheme.defaultTextStyleOf(context);
    final spec = GlassPresets.resolve(
      brightness: brightness,
      profile: theme.profile,
      role: GlassSurfaceRole.popover,
      tintAmount: theme.tintAmount,
      reduceTransparency: reduceTransparency,
      highContrast: highContrast,
    );

    final finalDx = _menuRect.center.dx - _anchorRect.center.dx;
    final finalDy = _menuRect.center.dy - _anchorRect.center.dy;
    final scaleDelta = LiquidMorphPhysics.computeScaleDelta(
      sourceSize: _anchorRect.size,
      targetSize: _menuRect.size,
    );

    const cardShape = LiquidRoundedSuperellipse(borderRadius: 24);

    return GlassTheme(
      data: theme,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _close,
        },
        child: Focus(
          autofocus: true,
          child: AnimatedBuilder(
          animation: _morph,
          builder: (context, _) {
            final t = _morph.value.clamp(0.0, 1.0);
            final state = _morph.computeState(
              finalDx: finalDx,
              finalDy: finalDy,
              scaleDelta: scaleDelta,
            );
            final scrimSigma = 6.0 * t;
            final scrimColor = (isDark
                    ? const Color(0x52000000)
                    : const Color(0x28000000))
                .withValues(alpha: (isDark ? 0.32 : 0.16) * t);
            final previewScale = ui.lerpDouble(1.0, 1.03, t)!;

            final cardLeft = ui.lerpDouble(
              _anchorRect.center.dx - _menuRect.width / 2,
              _menuRect.left,
              state.pathT.clamp(0.0, 1.1),
            )!;
            final cardTop = ui.lerpDouble(
              _anchorRect.center.dy - _menuRect.height / 2,
              _menuRect.top,
              state.pathT.clamp(0.0, 1.1),
            )!;
            final cardScale = ui.lerpDouble(
              0.76,
              1.0,
              state.sizeT.clamp(0.0, 1.04),
            )!;

            final cardInner = InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: DefaultTextStyle(
                style: baseTextStyle,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final action in widget.actions)
                        _ContextActionRow(
                          action: action,
                          isDark: isDark,
                          onTap: () => _close(action.onPressed),
                        ),
                    ],
                  ),
                ),
              ),
            );

            final Widget actionCard = reduceTransparency
                ? Opacity(
                    opacity: state.platterOpacity.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: cardShape.copyWith(
                          side: BorderSide(
                            color: spec.borderColor,
                            width: spec.borderWidth,
                          ),
                        ),
                        color: spec.opaqueFillColor,
                        shadows: spec.shadows,
                      ),
                      child: ClipPath(
                        clipper: const ShapeBorderClipper(shape: cardShape),
                        child: cardInner,
                      ),
                    ),
                  )
                : GlassLayer(
                    role: GlassSurfaceRole.popover,
                    child: LiquidGlassVisibility(
                      visibility: state.platterOpacity.clamp(0.0, 1.0),
                      child: LiquidGlass(
                        shape: cardShape,
                        appearance: spec.appearance,
                        shadows: spec.shadows,
                        child: cardInner,
                      ),
                    ),
                  );

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _close,
                    child: reduceTransparency
                        ? ColoredBox(color: scrimColor)
                        : BackdropFilter(
                            filter: ui.ImageFilter.blur(
                              sigmaX: math.max(0.001, scrimSigma),
                              sigmaY: math.max(0.001, scrimSigma),
                            ),
                            child: ColoredBox(color: scrimColor),
                          ),
                  ),
                ),
                Positioned(
                  left: _anchorRect.left,
                  top: _anchorRect.top,
                  width: _anchorRect.width,
                  height: _anchorRect.height,
                  child: IgnorePointer(
                    child: Transform.scale(
                      scale: previewScale,
                      child: DefaultTextStyle(
                        style: baseTextStyle,
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
                if (state.isPlatterActive)
                  Positioned(
                    left: cardLeft,
                    top: cardTop,
                    width: _menuRect.width,
                    child: Transform.scale(
                      scale: cardScale,
                      alignment: Alignment.topLeft,
                      child: actionCard,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _anchorKey,
      behavior: HitTestBehavior.opaque,
      onLongPress: _open,
      onSecondaryTapUp: (d) => _open(pointerGlobal: d.globalPosition),
      child: widget.child,
    );
  }
}

class _ContextActionRow extends StatefulWidget {
  const _ContextActionRow({
    required this.action,
    required this.isDark,
    required this.onTap,
  });

  final GlassContextMenuAction action;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_ContextActionRow> createState() => _ContextActionRowState();
}

class _ContextActionRowState extends State<_ContextActionRow> {
  static const Color _transparent = Color(0x00000000);
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final fg = widget.action.isDestructive
        ? const Color(0xFFFF453A)
        : (widget.isDark ? const Color(0xFFF5F5F7) : const Color(0xFF14161B));
    final bg = _pressed
        ? (widget.isDark ? const Color(0x28FFFFFF) : const Color(0x18000000))
        : (_hovered
            ? (widget.isDark ? const Color(0x18FFFFFF) : const Color(0x0E000000))
            : _transparent);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 90),
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: ShapeDecoration(
            shape: const RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            color: bg,
          ),
          child: Row(
            children: [
              if (widget.action.icon != null) ...[
                IconTheme.merge(
                  data: IconThemeData(size: 17, color: fg),
                  child: widget.action.icon!,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.15,
                    color: fg,
                    decoration: TextDecoration.none,
                  ),
                  child: widget.action.child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
