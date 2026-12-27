import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../motion/liquid_morph_physics.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// Shared inherited scope published by [GlassMorphPillHost] so nested
/// [GlassPopover] and [GlassMenu] triggers automatically morph from the outer
/// pill container and hide it while open.
class GlassMorphPillScope extends InheritedWidget {
  const GlassMorphPillScope({
    super.key,
    required this.sourceKey,
    required this.onOverlayActiveChanged,
    this.placeholderBuilder,
    super.child = const SizedBox.shrink(),
  });

  /// Key of the outer pill container used as the morph origin.
  final GlobalKey sourceKey;

  /// Notifies the host when a descendant overlay becomes active or inactive.
  final ValueChanged<bool> onOverlayActiveChanged;

  /// Optional start-of-morph placeholder matching the pill's resting contents.
  final WidgetBuilder? placeholderBuilder;

  /// Returns the nearest [GlassMorphPillScope], if any.
  static GlassMorphPillScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GlassMorphPillScope>();
  }

  @override
  bool updateShouldNotify(GlassMorphPillScope oldWidget) =>
      sourceKey != oldWidget.sourceKey ||
      onOverlayActiveChanged != oldWidget.onOverlayActiveChanged ||
      placeholderBuilder != oldWidget.placeholderBuilder;
}

/// Shared Liquid Glass pill container coordinating in-place morphing for one or
/// more descendant [GlassPopover] or [GlassMenu] triggers without manual
/// `GlobalKey`, ref-counting, or `Opacity`/`IgnorePointer` boilerplate.
class GlassMorphPillHost extends StatefulWidget {
  const GlassMorphPillHost({
    super.key,
    required this.child,
    this.placeholderBuilder,
    this.shape = const LiquidRoundedSuperellipse(borderRadius: 22),
    this.height = 44,
    this.padding = const EdgeInsets.symmetric(horizontal: 4),
    this.role = GlassSurfaceRole.chrome,
    this.useOwnLayer = false,
    this.grouped = false,
    this.surfaceStyle,
  });

  /// Controls housed inside the shared pill (typically icons and popovers).
  final Widget child;

  /// Optional resting-state placeholder cross-dissolved during the morph.
  final WidgetBuilder? placeholderBuilder;

  /// Continuous pill silhouette shape.
  final LiquidShape shape;

  /// Pill height in logical pixels.
  final double height;

  /// Inner horizontal/vertical padding around [child].
  final EdgeInsetsGeometry padding;

  /// Semantic surface role for the pill background.
  final GlassSurfaceRole role;

  /// Forces the pill surface onto its own [LiquidGlassLayer].
  final bool useOwnLayer;

  /// Joins an ancestor [LiquidGlassBlendGroup].
  final bool grouped;

  /// Overrides [InheritedGlassSurfaceStyle.of].
  final GlassSurfaceStyle? surfaceStyle;

  @override
  State<GlassMorphPillHost> createState() => _GlassMorphPillHostState();
}

class _GlassMorphPillHostState extends State<GlassMorphPillHost> {
  final GlobalKey _pillKey = GlobalKey();
  int _activeOverlayCount = 0;

  void _handleOverlayActiveChanged(bool active) {
    if (!mounted) return;
    final next = active
        ? _activeOverlayCount + 1
        : (_activeOverlayCount > 0 ? _activeOverlayCount - 1 : 0);
    if (next == _activeOverlayCount) return;
    setState(() => _activeOverlayCount = next);
  }

  @override
  Widget build(BuildContext context) {
    final isMorphed = _activeOverlayCount > 0;
    return GlassMorphPillScope(
      sourceKey: _pillKey,
      onOverlayActiveChanged: _handleOverlayActiveChanged,
      placeholderBuilder: widget.placeholderBuilder,
      child: SizedBox(
        key: _pillKey,
        height: widget.height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isMorphed)
              Positioned.fill(
                child: GlassContainer(
                  height: widget.height,
                  shape: widget.shape,
                  role: widget.role,
                  useOwnLayer: widget.useOwnLayer,
                  grouped: widget.grouped,
                  surfaceStyle: widget.surfaceStyle,
                  child: const SizedBox.expand(),
                ),
              ),
            Padding(
              padding: widget.padding,
              child: Opacity(
                opacity: isMorphed ? 0.0 : 1.0,
                child: IgnorePointer(
                  ignoring: isMorphed,
                  child: InheritedGlassSurfaceStyle(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared trigger wrapper for [GlassMenu] and [GlassPopover] handling inline
/// SDF unmounting (for in-place morphs) and recoil transforms (for detached
/// metaball morphs).
class GlassAnchoredTriggerShell extends StatelessWidget {
  const GlassAnchoredTriggerShell({
    super.key,
    required this.triggerKey,
    required this.trigger,
    required this.isOverlayAttached,
    required this.inPlaceMorph,
    required this.hasExternalMorphSource,
    required this.morphFromZero,
    required this.triggerRect,
    required this.targetRect,
    required this.morphController,
  });

  final GlobalKey triggerKey;
  final Widget trigger;
  final bool isOverlayAttached;
  final bool inPlaceMorph;
  final bool hasExternalMorphSource;
  final bool morphFromZero;
  final Rect triggerRect;
  final Rect targetRect;
  final GlassMorphController morphController;

  /// Extracts a leading icon from a [GlassIconButton] trigger for morph crossfade.
  static Widget? extractTriggerIcon(Widget? widget) {
    if (widget is GlassIconButton) return widget.icon;
    return null;
  }

  /// Extracts custom content from a [GlassButton] trigger for morph crossfade.
  static Widget? extractTriggerPlaceholder(Widget? widget) {
    if (widget is GlassButton && widget.child != null) return widget.child;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    Widget child = trigger;
    if (isOverlayAttached && !morphFromZero) {
      if (inPlaceMorph) {
        if (!hasExternalMorphSource) {
          // Unmount the inline LiquidGlass trigger completely so its SDF shape
          // is unregistered from the ancestor LiquidGlassLayer while open.
          child = SizedBox.fromSize(size: triggerRect.size);
        }
      } else {
        final finalDx = targetRect.center.dx - triggerRect.center.dx;
        final finalDy = targetRect.center.dy - triggerRect.center.dy;
        final state = morphController.computeState(
          finalDx: finalDx,
          finalDy: finalDy,
        );
        child = Transform.translate(
          offset: Offset(state.triggerPushDx, state.triggerPushDy),
          child: Transform.scale(scale: state.triggerImpactScale, child: child),
        );
      }
    }
    return KeyedSubtree(key: triggerKey, child: child);
  }
}

/// Manages the lifecycle of an anchored [OverlayEntry], including anchor
/// measurement, focus capture/restoration, and idempotent disposal.
class GlassAnchoredOverlaySession {
  OverlayEntry? _entry;
  FocusScopeNode? _focusScopeNode;
  FocusNode? _previousFocus;
  bool _reportedActive = false;
  bool _disposed = false;

  /// Whether an overlay entry is currently inserted.
  bool get isAttached => _entry != null;

  /// Measures the anchor rectangle and enclosing overlay bounds.
  static ({OverlayState overlay, Rect triggerRect, Size viewportSize})?
  measureAnchor({
    required BuildContext context,
    required GlobalKey triggerKey,
    GlobalKey? morphSourceKey,
    bool useRootOverlay = true,
  }) {
    final sourceBox =
        morphSourceKey?.currentContext?.findRenderObject() as RenderBox?;
    final box = (sourceBox != null && sourceBox.hasSize)
        ? sourceBox
        : triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;

    final overlay = Overlay.of(context, rootOverlay: useRootOverlay);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return null;

    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    return (
      overlay: overlay,
      triggerRect: topLeft & box.size,
      viewportSize: overlayBox.size,
    );
  }

  /// Inserts a new [OverlayEntry], replacing any stale entry without emitting
  /// a spurious inactive notification.
  void insert({
    required OverlayState overlay,
    required WidgetBuilder builder,
    ValueChanged<bool>? onActiveChanged,
  }) {
    if (_disposed) return;
    _previousFocus ??= FocusManager.instance.primaryFocus;
    remove(notify: false, restoreFocus: false);
    final scopeNode = FocusScopeNode(debugLabel: 'GlassAnchoredOverlay');
    _focusScopeNode = scopeNode;
    final entry = OverlayEntry(
      builder: (context) =>
          FocusScope(node: scopeNode, autofocus: true, child: builder(context)),
    );
    _entry = entry;
    overlay.insert(entry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed ||
          !identical(_entry, entry) ||
          !scopeNode.canRequestFocus) {
        return;
      }
      scopeNode.requestFocus();
    });
    if (!_reportedActive) {
      _reportedActive = true;
      onActiveChanged?.call(true);
    }
  }

  /// Marks the active entry for rebuild if present.
  void markNeedsBuild() {
    _entry?.markNeedsBuild();
  }

  /// Removes the active entry idempotently and optionally restores focus to the
  /// node that held focus before the overlay opened.
  void remove({
    ValueChanged<bool>? onActiveChanged,
    bool restoreFocus = true,
    bool notify = true,
  }) {
    final entry = _entry;
    _entry = null;
    final scopeNode = _focusScopeNode;
    _focusScopeNode = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    } else if (entry != null) {
      try {
        entry.remove();
      } on Object {
        // Entry was already detached by an ancestor overlay teardown.
      }
    }
    if (scopeNode != null) {
      scopeNode.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) => scopeNode.dispose());
    }

    if (restoreFocus && !_disposed) {
      final previous = _previousFocus;
      _previousFocus = null;
      if (previous != null &&
          previous.canRequestFocus &&
          previous.context != null &&
          previous.context!.mounted) {
        previous.requestFocus();
      }
    } else if (notify) {
      _previousFocus = null;
    }

    if (entry != null && notify && _reportedActive) {
      _reportedActive = false;
      if (!_disposed) {
        onActiveChanged?.call(false);
      }
    }
  }

  /// Cleans up the session during widget disposal without notifying listeners
  /// or restoring focus onto a tearing-down tree.
  void dispose() {
    _disposed = true;
    _previousFocus = null;
    remove(notify: false, restoreFocus: false);
    _reportedActive = false;
  }
}
