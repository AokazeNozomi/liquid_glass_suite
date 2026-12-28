import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../controls/glass_button.dart';
import '../surfaces/glass_container.dart';
import '../theme/glass_presets.dart';
import '../theme/glass_theme.dart';

/// `44pt` Liquid Glass search capsule with animated clear glyph and sliding
/// Cancel button.
class GlassSearchBar extends StatefulWidget {
  const GlassSearchBar({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder = 'Search',
    this.autofocus = false,
    this.showsCancelButton = false,
    this.cancelButtonAlwaysVisible = false,
    this.cancelAsIcon = false,
    this.height = 44,
    this.onChanged,
    this.onSubmitted,
    this.onCancel,
    this.tintColor,
    this.surfaceStyle,
    this.useOwnLayer = false,
    this.grouped = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String placeholder;
  final bool autofocus;
  final bool showsCancelButton;
  final bool cancelButtonAlwaysVisible;
  final bool cancelAsIcon;
  final double height;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCancel;

  /// Optional glass tint override applied to the capsule and cancel button.
  final Color? tintColor;

  final GlassSurfaceStyle? surfaceStyle;
  final bool useOwnLayer;

  /// Joins an ancestor [LiquidGlassBlendGroup].
  final bool grouped;

  @override
  State<GlassSearchBar> createState() => _GlassSearchBarState();
}

class _GlassSearchBarState extends State<GlassSearchBar> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  bool _hasFocus = false;
  bool _hasText = false;

  TextEditingController get _controller =>
      widget.controller ?? (_internalController ??= TextEditingController());
  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
    _hasFocus = _focusNode.hasFocus;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(GlassSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      final previousController = oldWidget.controller ?? _internalController;
      previousController?.removeListener(_onTextChanged);
      if (oldWidget.controller == null && widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _controller.addListener(_onTextChanged);
      _hasText = _controller.text.isNotEmpty;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      final previousFocusNode = oldWidget.focusNode ?? _internalFocusNode;
      previousFocusNode?.removeListener(_onFocusChanged);
      if (oldWidget.focusNode == null && widget.focusNode != null) {
        _internalFocusNode?.dispose();
        _internalFocusNode = null;
      }
      _focusNode.addListener(_onFocusChanged);
      _hasFocus = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final next = _controller.text.isNotEmpty;
    if (next != _hasText) setState(() => _hasText = next);
  }

  void _onFocusChanged() {
    final next = _focusNode.hasFocus;
    if (next != _hasFocus) setState(() => _hasFocus = next);
  }

  void _handleClear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focusNode.requestFocus();
  }

  void _handleCancel() {
    _controller.clear();
    _focusNode.unfocus();
    widget.onChanged?.call('');
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final reduceMotion = GlassTheme.reduceMotionOf(context);
    final fg = colors.labelPrimary;
    final secondary = colors.labelSecondary;
    final showCancel =
        widget.cancelButtonAlwaysVisible ||
        (widget.showsCancelButton && _hasFocus);

    final hasCancelAction =
        widget.onCancel != null ||
        widget.showsCancelButton ||
        widget.cancelButtonAlwaysVisible;
    Widget textField = CupertinoTextField.borderless(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      padding: EdgeInsets.zero,
      placeholder: widget.placeholder,
      placeholderStyle: TextStyle(fontSize: 15, color: secondary),
      style: TextStyle(fontSize: 15, letterSpacing: -0.15, color: fg),
      cursorColor: colors.accentLink,
    );
    if (hasCancelAction) {
      textField = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _handleCancel,
        },
        child: textField,
      );
    }

    final capsule = GlassContainer(
      height: widget.height,
      shape: LiquidRoundedSuperellipse(borderRadius: widget.height / 2),
      role: GlassSurfaceRole.chrome,
      tintColor: widget.tintColor,
      surfaceStyle: widget.surfaceStyle,
      useOwnLayer: widget.useOwnLayer,
      grouped: widget.grouped,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(CupertinoIcons.search, size: 19, color: secondary),
          const SizedBox(width: 8),
          Expanded(child: textField),
          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 140),
            child: _hasText
                ? Semantics(
                    button: true,
                    label: 'Clear search',
                    child: GestureDetector(
                      key: const ValueKey('clear'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _handleClear,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6),
                        child: Icon(
                          CupertinoIcons.clear_circled_solid,
                          size: 18,
                          color: secondary,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('empty')),
          ),
        ],
      ),
    );

    final cancelWidget = showCancel
        ? Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: widget.cancelAsIcon
                ? GlassIconButton(
                    size: widget.height,
                    semanticLabel: 'Close search',
                    icon: Icon(CupertinoIcons.xmark, size: 18, color: fg),
                    tintColor: widget.tintColor,
                    surfaceStyle: widget.surfaceStyle,
                    useOwnLayer: widget.useOwnLayer,
                    grouped: widget.grouped,
                    onPressed: _handleCancel,
                  )
                : GlassButton(
                    label: 'Cancel',
                    height: widget.height,
                    shape: LiquidRoundedSuperellipse(
                      borderRadius: widget.height / 2,
                    ),
                    tintColor: widget.tintColor,
                    surfaceStyle: widget.surfaceStyle,
                    useOwnLayer: widget.useOwnLayer,
                    grouped: widget.grouped,
                    onTap: _handleCancel,
                  ),
          )
        : const SizedBox.shrink();

    return Row(
      children: [
        Expanded(child: capsule),
        if (reduceMotion)
          cancelWidget
        else
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.centerStart,
            child: cancelWidget,
          ),
      ],
    );
  }
}
