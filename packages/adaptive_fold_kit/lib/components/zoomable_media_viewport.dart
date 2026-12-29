import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

/// Programmatic controller for [ZoomableMediaViewport].
///
/// Backed by a [TransformationController] so callers can inspect the live
/// transform matrix, query [isZoomed], or drive [zoomIn], [zoomOut],
/// [resetZoom], and [zoomTo] from keyboard shortcuts or chrome controls.
class ZoomableMediaViewportController extends ChangeNotifier {
  ZoomableMediaViewportController({
    TransformationController? transformationController,
  }) : _ownsTransformationController = transformationController == null,
       _transformationController =
           transformationController ?? TransformationController() {
    _transformationController.addListener(_onTransformChanged);
  }

  final bool _ownsTransformationController;
  final TransformationController _transformationController;
  _ZoomableMediaViewportState? _state;

  /// Underlying transform controller driving the viewport matrix.
  TransformationController get transformationController =>
      _transformationController;

  /// Current uniform zoom scale.
  double get scale => _transformationController.value.getMaxScaleOnAxis();

  /// Whether the viewport is currently zoomed beyond resting `1.0×`.
  bool get isZoomed => scale > ZoomableMediaViewport._zoomedThreshold;

  /// Zooms in multiplicatively by [factor] around [focalPoint] (defaults to
  /// viewport center when attached).
  void zoomIn({double factor = 1.5, Offset? focalPoint}) {
    final target = scale * factor;
    zoomTo(target, focalPoint: focalPoint);
  }

  /// Zooms out multiplicatively by [factor] around [focalPoint] (defaults to
  /// viewport center when attached).
  void zoomOut({double factor = 1.5, Offset? focalPoint}) {
    final target = scale / factor;
    zoomTo(target, focalPoint: focalPoint);
  }

  /// Resets the viewport back to resting `1.0×` identity.
  void resetZoom({bool animate = true}) {
    final state = _state;
    if (state != null && state.mounted) {
      state._resetZoom(animate: animate);
      return;
    }
    _transformationController.value = Matrix4.identity();
  }

  /// Animates or jumps to [targetScale] around [focalPoint].
  void zoomTo(double targetScale, {Offset? focalPoint, bool animate = true}) {
    final state = _state;
    if (state != null && state.mounted) {
      state._zoomTo(targetScale, focalPoint: focalPoint, animate: animate);
      return;
    }
    final clampedScale = targetScale.clamp(
      ZoomableMediaViewport._defaultMinScale,
      ZoomableMediaViewport._defaultMaxScale,
    );
    if (clampedScale <= ZoomableMediaViewport._zoomedThreshold) {
      _transformationController.value = Matrix4.identity();
      return;
    }
    final current = _transformationController.value;
    final s0 = current.getMaxScaleOnAxis();
    final t0 = current.getTranslation();
    final pivot = focalPoint ?? Offset.zero;
    final ratio = s0 > 0 ? (clampedScale / s0) : 1.0;
    final tx = pivot.dx - ratio * (pivot.dx - t0.x);
    final ty = pivot.dy - ratio * (pivot.dy - t0.y);
    _transformationController.value = _buildTransformMatrix(
      clampedScale,
      tx,
      ty,
    );
  }

  void _attach(_ZoomableMediaViewportState state) {
    _state = state;
  }

  void _detach(_ZoomableMediaViewportState state) {
    if (_state == state) _state = null;
  }

  void _onTransformChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _state = null;
    _transformationController.removeListener(_onTransformChanged);
    if (_ownsTransformationController) {
      _transformationController.dispose();
    }
    super.dispose();
  }
}

/// Interactive media viewport supporting touch pinch zoom, focal double-tap
/// zoom, macOS/desktop trackpad pan-zoom, `Cmd/Ctrl + Scroll` focal zoom,
/// click-drag panning when zoomed, and optional `1.0×`-only vertical dismiss.
class ZoomableMediaViewport extends StatefulWidget {
  const ZoomableMediaViewport({
    super.key,
    required this.child,
    this.controller,
    this.minScale = _defaultMinScale,
    this.maxScale = _defaultMaxScale,
    this.doubleTapScale = 2.5,
    this.shouldHandleDoubleTap,
    this.onZoomChanged,
    this.onInteractionActiveChanged,
    this.enableVerticalDismiss = false,
    this.onDismissDragUpdate,
    this.onDismissDragEnd,
    this.onDismissDragCancel,
    this.clipBehavior = Clip.hardEdge,
  }) : assert(minScale > 0),
       assert(maxScale >= minScale),
       assert(doubleTapScale >= minScale && doubleTapScale <= maxScale);

  static const double _defaultMinScale = 1.0;
  static const double _defaultMaxScale = 5.0;
  static const double _zoomedThreshold = 1.01;
  static const double _snapResetThreshold = 0.02;
  static const double _scrollZoomSensitivity = 260.0;

  final Widget child;
  final ZoomableMediaViewportController? controller;
  final double minScale;
  final double maxScale;
  final double doubleTapScale;
  final bool Function(Offset localPosition, Size viewportSize)?
  shouldHandleDoubleTap;
  final ValueChanged<bool>? onZoomChanged;
  final ValueChanged<bool>? onInteractionActiveChanged;
  final bool enableVerticalDismiss;
  final ValueChanged<DragUpdateDetails>? onDismissDragUpdate;
  final ValueChanged<DragEndDetails>? onDismissDragEnd;
  final VoidCallback? onDismissDragCancel;
  final Clip clipBehavior;

  @override
  State<ZoomableMediaViewport> createState() => _ZoomableMediaViewportState();
}

Matrix4 _buildTransformMatrix(double scale, double tx, double ty) {
  return Matrix4.diagonal3Values(scale, scale, 1.0)
    ..setTranslationRaw(tx, ty, 0.0);
}

class _ZoomableMediaViewportState extends State<ZoomableMediaViewport>
    with SingleTickerProviderStateMixin {
  static const SpringDescription _zoomSpring = SpringDescription(
    mass: 1.0,
    stiffness: 360.0,
    damping: 32.0,
  );

  ZoomableMediaViewportController? _internalController;
  late final AnimationController _springController;

  Size _viewportSize = Size.zero;
  double _startScale = 1.0;
  Offset _startOffset = Offset.zero;
  double _targetScale = 1.0;
  Offset _targetOffset = Offset.zero;

  double _gestureStartScale = 1.0;
  Offset _lastFocalPoint = Offset.zero;
  Offset _doubleTapFocalPoint = Offset.zero;
  double _lastPanZoomScale = 1.0;

  final Set<int> _activeTouchPointers = <int>{};
  bool _isGestureActive = false;
  bool _isTrackpadPinching = false;
  bool _isDismissDragging = false;
  bool _isAnimating = false;
  bool _lastIsZoomed = false;
  bool _lastInteractionActive = false;

  ZoomableMediaViewportController get _controller =>
      widget.controller ??
      (_internalController ??= ZoomableMediaViewportController());

  TransformationController get _transformController =>
      _controller.transformationController;

  double get _currentScale => _transformController.value.getMaxScaleOnAxis();

  Offset get _currentOffset {
    final t = _transformController.value.getTranslation();
    return Offset(t.x, t.y);
  }

  bool get _isZoomed => _currentScale > ZoomableMediaViewport._zoomedThreshold;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpringTick)
      ..addStatusListener(_onSpringStatus);
    _controller._attach(this);
    _transformController.addListener(_onTransformChanged);
    _lastIsZoomed = _isZoomed;
    _lastInteractionActive = _lastIsZoomed;
  }

  @override
  void didUpdateWidget(covariant ZoomableMediaViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final oldController = oldWidget.controller ?? _internalController;
      oldController?._detach(this);
      oldController?.transformationController.removeListener(
        _onTransformChanged,
      );
      if (oldWidget.controller == null && widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _controller._attach(this);
      _transformController.addListener(_onTransformChanged);
      _lastIsZoomed = _isZoomed;
      _lastInteractionActive = _computeInteractionActive();
    }
  }

  @override
  void dispose() {
    _activeTouchPointers.clear();
    _springController
      ..removeListener(_onSpringTick)
      ..removeStatusListener(_onSpringStatus)
      ..dispose();
    _transformController.removeListener(_onTransformChanged);
    _controller._detach(this);
    _internalController?.dispose();
    super.dispose();
  }

  bool _computeInteractionActive() =>
      _isGestureActive ||
      _isTrackpadPinching ||
      _isDismissDragging ||
      _isAnimating ||
      _isZoomed;

  void _syncCallbacks() {
    final zoomed = _isZoomed;
    final active = _computeInteractionActive();
    final zoomChanged = zoomed != _lastIsZoomed;
    final activeChanged = active != _lastInteractionActive;
    _lastIsZoomed = zoomed;
    _lastInteractionActive = active;
    if (zoomChanged && mounted) {
      setState(() {});
      widget.onZoomChanged?.call(zoomed);
    }
    if (activeChanged && mounted) {
      widget.onInteractionActiveChanged?.call(active);
    }
  }

  void _onTransformChanged() {
    _syncCallbacks();
  }

  Offset _clampOffset(double scale, Offset offset) {
    if (scale <= 1.0) return Offset.zero;
    if (_viewportSize.width <= 0 || _viewportSize.height <= 0) return offset;
    final minX = _viewportSize.width * (1.0 - scale);
    final minY = _viewportSize.height * (1.0 - scale);
    return Offset(offset.dx.clamp(minX, 0.0), offset.dy.clamp(minY, 0.0));
  }

  Offset _focalTranslate({
    required double fromScale,
    required Offset fromOffset,
    required double toScale,
    required Offset focalPoint,
  }) {
    final ratio = fromScale > 0 ? (toScale / fromScale) : 1.0;
    final raw = Offset(
      focalPoint.dx - ratio * (focalPoint.dx - fromOffset.dx),
      focalPoint.dy - ratio * (focalPoint.dy - fromOffset.dy),
    );
    return _clampOffset(toScale, raw);
  }

  Offset _defaultFocalPoint() => _viewportSize.isEmpty
      ? Offset.zero
      : Offset(_viewportSize.width / 2.0, _viewportSize.height / 2.0);

  void _setTransformImmediate(double scale, Offset offset) {
    final clampedScale = scale.clamp(widget.minScale, widget.maxScale);
    if (clampedScale <= 1.0) {
      _transformController.value = Matrix4.identity();
      return;
    }
    final clampedOffset = _clampOffset(clampedScale, offset);
    _transformController.value = _buildTransformMatrix(
      clampedScale,
      clampedOffset.dx,
      clampedOffset.dy,
    );
  }

  void _stopAnimation() {
    if (_springController.isAnimating || _isAnimating) {
      _springController.stop();
      _isAnimating = false;
    }
  }

  void _animateTo(double scale, Offset offset, {required bool animate}) {
    final clampedScale = scale.clamp(widget.minScale, widget.maxScale);
    final clampedOffset = clampedScale <= 1.0
        ? Offset.zero
        : _clampOffset(clampedScale, offset);
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    if (!animate || reduceMotion) {
      _stopAnimation();
      _setTransformImmediate(clampedScale, clampedOffset);
      _syncCallbacks();
      return;
    }

    _startScale = _currentScale;
    _startOffset = _currentOffset;
    _targetScale = clampedScale;
    _targetOffset = clampedOffset;

    if ((_startScale - _targetScale).abs() < 1e-4 &&
        (_startOffset - _targetOffset).distance < 0.1) {
      _stopAnimation();
      _setTransformImmediate(_targetScale, _targetOffset);
      _syncCallbacks();
      return;
    }

    _isAnimating = true;
    _syncCallbacks();
    _springController
      ..value = 0.0
      ..animateWith(SpringSimulation(_zoomSpring, 0.0, 1.0, 0.0));
  }

  void _onSpringTick() {
    if (!_isAnimating) return;
    final t = _springController.value;
    final scale = _startScale + (_targetScale - _startScale) * t;
    final offset = Offset(
      _startOffset.dx + (_targetOffset.dx - _startOffset.dx) * t,
      _startOffset.dy + (_targetOffset.dy - _startOffset.dy) * t,
    );
    final safeScale = scale.clamp(widget.minScale, widget.maxScale);
    if (safeScale <= 1.0 && _targetScale <= 1.0) {
      _transformController.value = Matrix4.identity();
      return;
    }
    final clampedOffset = _clampOffset(safeScale, offset);
    _transformController.value = _buildTransformMatrix(
      safeScale,
      clampedOffset.dx,
      clampedOffset.dy,
    );
  }

  void _onSpringStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      if (!_isAnimating) return;
      _isAnimating = false;
      _setTransformImmediate(_targetScale, _targetOffset);
      _syncCallbacks();
    }
  }

  void _resetZoom({bool animate = true}) {
    _animateTo(widget.minScale, Offset.zero, animate: animate);
  }

  void _zoomTo(double targetScale, {Offset? focalPoint, bool animate = true}) {
    final clampedScale = targetScale.clamp(widget.minScale, widget.maxScale);
    if (clampedScale <= ZoomableMediaViewport._zoomedThreshold) {
      _resetZoom(animate: animate);
      return;
    }
    final pivot = focalPoint ?? _defaultFocalPoint();
    final nextOffset = _focalTranslate(
      fromScale: _currentScale,
      fromOffset: _currentOffset,
      toScale: clampedScale,
      focalPoint: pivot,
    );
    _animateTo(clampedScale, nextOffset, animate: animate);
  }

  void _handleScaleStart(ScaleStartDetails details) {
    if (!_isZoomed && details.pointerCount < 2) return;
    _stopAnimation();
    _gestureStartScale = _currentScale;
    _lastFocalPoint = details.localFocalPoint;
    _isGestureActive = true;
    _syncCallbacks();
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    if (!_isGestureActive) {
      if (!_isZoomed && details.pointerCount < 2) return;
      _stopAnimation();
      _gestureStartScale = _currentScale;
      _lastFocalPoint = details.localFocalPoint;
      _isGestureActive = true;
      _syncCallbacks();
    }

    final panDelta = details.localFocalPoint - _lastFocalPoint;
    _lastFocalPoint = details.localFocalPoint;

    final prevScale = _currentScale;
    final prevOffset = _currentOffset;
    if (details.pointerCount >= 2 || (details.scale - 1.0).abs() > 1e-4) {
      final targetScale = (_gestureStartScale * details.scale).clamp(
        widget.minScale,
        widget.maxScale,
      );
      final afterPan = prevOffset + panDelta;
      final nextOffset = _focalTranslate(
        fromScale: prevScale,
        fromOffset: afterPan,
        toScale: targetScale,
        focalPoint: details.localFocalPoint,
      );
      _setTransformImmediate(targetScale, nextOffset);
    } else if (_isZoomed) {
      _setTransformImmediate(prevScale, prevOffset + panDelta);
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    if (!_isGestureActive) return;
    _isGestureActive = false;
    if (_currentScale <=
        widget.minScale + ZoomableMediaViewport._snapResetThreshold) {
      _resetZoom(animate: true);
    }
    _syncCallbacks();
  }

  void _handleDoubleTap() {
    if (_isZoomed) {
      _resetZoom(animate: true);
    } else {
      _zoomTo(
        widget.doubleTapScale,
        focalPoint: _doubleTapFocalPoint,
        animate: true,
      );
    }
  }

  void _handlePanZoomStart(PointerPanZoomStartEvent event) {
    _stopAnimation();
    _isTrackpadPinching = false;
    _lastPanZoomScale = 1.0;
  }

  void _handlePanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if (!_isTrackpadPinching && (event.scale - 1.0).abs() > 1e-4) {
      _isTrackpadPinching = true;
      _stopAnimation();
      _syncCallbacks();
    }

    final prevScale = _currentScale;
    final prevOffset = _currentOffset;

    if (_isTrackpadPinching) {
      final safeLast = _lastPanZoomScale > 0 ? _lastPanZoomScale : 1.0;
      final stepFactor = event.scale / safeLast;
      _lastPanZoomScale = event.scale;
      final nextScale = (prevScale * stepFactor).clamp(
        widget.minScale,
        widget.maxScale,
      );
      final afterPan = prevOffset + event.localPanDelta;
      final nextOffset = _focalTranslate(
        fromScale: prevScale,
        fromOffset: afterPan,
        toScale: nextScale,
        focalPoint: event.localPosition,
      );
      _setTransformImmediate(nextScale, nextOffset);
    } else if (_isZoomed && event.localPanDelta != Offset.zero) {
      _setTransformImmediate(prevScale, prevOffset + event.localPanDelta);
    }
  }

  void _handlePanZoomEnd(PointerPanZoomEndEvent event) {
    final wasPinching = _isTrackpadPinching;
    _isTrackpadPinching = false;
    _lastPanZoomScale = 1.0;
    if (wasPinching &&
        _currentScale <=
            widget.minScale + ZoomableMediaViewport._snapResetThreshold) {
      _resetZoom(animate: true);
    }
    _syncCallbacks();
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0.0) return;
    final keys = HardwareKeyboard.instance;
    if (!keys.isMetaPressed && !keys.isControlPressed) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (
      PointerSignalEvent resolved,
    ) {
      if (!mounted || resolved is! PointerScrollEvent) return;
      _stopAnimation();
      final factor = math.exp(
        -resolved.scrollDelta.dy / ZoomableMediaViewport._scrollZoomSensitivity,
      );
      final nextScale = (_currentScale * factor).clamp(
        widget.minScale,
        widget.maxScale,
      );
      if (nextScale <= widget.minScale + 0.01) {
        _setTransformImmediate(widget.minScale, Offset.zero);
      } else {
        final nextOffset = _focalTranslate(
          fromScale: _currentScale,
          fromOffset: _currentOffset,
          toScale: nextScale,
          focalPoint: resolved.localPosition,
        );
        _setTransformImmediate(nextScale, nextOffset);
      }
      _syncCallbacks();
    });
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch) {
      _activeTouchPointers.add(event.pointer);
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    _activeTouchPointers.remove(event.pointer);
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _activeTouchPointers.remove(event.pointer);
  }

  bool _shouldHandleDoubleTapPointer(PointerDownEvent event) {
    final filter = widget.shouldHandleDoubleTap;
    if (filter == null) return true;
    return filter(event.localPosition, _viewportSize);
  }

  @override
  Widget build(BuildContext context) {
    final gestures = <Type, GestureRecognizerFactory>{
      _ViewportScaleGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<_ViewportScaleGestureRecognizer>(
            () => _ViewportScaleGestureRecognizer(
              isPanEnabled: () => _isZoomed,
              debugOwner: this,
            ),
            (_ViewportScaleGestureRecognizer instance) {
              instance.isPanEnabled = () => _isZoomed;
              instance
                ..onStart = _handleScaleStart
                ..onUpdate = _handleScaleUpdate
                ..onEnd = _handleScaleEnd;
            },
          ),
      _ViewportDoubleTapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<
            _ViewportDoubleTapGestureRecognizer
          >(
            () => _ViewportDoubleTapGestureRecognizer(
              shouldHandlePointer: _shouldHandleDoubleTapPointer,
              debugOwner: this,
            ),
            (_ViewportDoubleTapGestureRecognizer instance) {
              instance.shouldHandlePointer = _shouldHandleDoubleTapPointer;
              instance
                ..onDoubleTapDown = (details) {
                  _doubleTapFocalPoint = details.localPosition;
                }
                ..onDoubleTap = _handleDoubleTap;
            },
          ),
      if (widget.enableVerticalDismiss && !_isZoomed)
        _SinglePointerVerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<
              _SinglePointerVerticalDragGestureRecognizer
            >(
              () => _SinglePointerVerticalDragGestureRecognizer(
                activeTouchPointerCount: () => _activeTouchPointers.length,
                debugOwner: this,
              ),
              (_SinglePointerVerticalDragGestureRecognizer instance) {
                instance.activeTouchPointerCount = () =>
                    _activeTouchPointers.length;
                instance
                  ..onStart = (_) {
                    _isDismissDragging = true;
                    _syncCallbacks();
                  }
                  ..onUpdate = (details) {
                    widget.onDismissDragUpdate?.call(details);
                  }
                  ..onEnd = (details) {
                    _isDismissDragging = false;
                    widget.onDismissDragEnd?.call(details);
                    _syncCallbacks();
                  }
                  ..onCancel = () {
                    _isDismissDragging = false;
                    widget.onDismissDragCancel?.call();
                    _syncCallbacks();
                  };
              },
            ),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final nextSize = Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : 0.0,
          constraints.hasBoundedHeight ? constraints.maxHeight : 0.0,
        );
        _viewportSize = nextSize;
        return RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: gestures,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _handlePointerDown,
            onPointerUp: _handlePointerUp,
            onPointerCancel: _handlePointerCancel,
            onPointerSignal: _handlePointerSignal,
            onPointerPanZoomStart: _handlePanZoomStart,
            onPointerPanZoomUpdate: _handlePanZoomUpdate,
            onPointerPanZoomEnd: _handlePanZoomEnd,
            child: ClipRect(
              clipBehavior: widget.clipBehavior,
              child: ValueListenableBuilder<Matrix4>(
                valueListenable: _transformController,
                builder: (_, matrix, child) => Transform(
                  transform: matrix,
                  alignment: Alignment.topLeft,
                  child: child,
                ),
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ViewportScaleGestureRecognizer extends ScaleGestureRecognizer {
  _ViewportScaleGestureRecognizer({
    required this.isPanEnabled,
    super.debugOwner,
  });

  bool Function() isPanEnabled;

  @override
  bool isPointerPanZoomAllowed(PointerPanZoomStartEvent event) => false;

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (pointerCount >= 2) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        !isPanEnabled() &&
        pointerCount < 2) {
      super.resolve(GestureDisposition.rejected);
      return;
    }
    super.resolve(disposition);
  }
}

class _SinglePointerVerticalDragGestureRecognizer
    extends VerticalDragGestureRecognizer {
  _SinglePointerVerticalDragGestureRecognizer({
    required this.activeTouchPointerCount,
    super.debugOwner,
  });

  int Function() activeTouchPointerCount;

  @override
  bool isPointerAllowed(PointerEvent event) {
    if (activeTouchPointerCount() >= 2) {
      return false;
    }
    return super.isPointerAllowed(event);
  }

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        activeTouchPointerCount() >= 2) {
      super.resolve(GestureDisposition.rejected);
      return;
    }
    super.resolve(disposition);
  }
}

class _ViewportDoubleTapGestureRecognizer extends DoubleTapGestureRecognizer {
  _ViewportDoubleTapGestureRecognizer({
    required this.shouldHandlePointer,
    super.debugOwner,
  });

  bool Function(PointerDownEvent event) shouldHandlePointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    if (!shouldHandlePointer(event)) return false;
    return super.isPointerAllowed(event);
  }
}
