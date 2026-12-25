import 'package:flutter/widgets.dart';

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
      builder: (context) => FocusScope(
        node: scopeNode,
        autofocus: true,
        child: builder(context),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !identical(_entry, entry) || !scopeNode.canRequestFocus) {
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
