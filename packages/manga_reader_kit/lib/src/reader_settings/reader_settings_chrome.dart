import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../../layout/spread_layout_engine.dart';
import 'reader_settings_painters.dart';

/// Concentric 3-tab header (`Reading` / `Display` / `Controls`) backed by
/// [GlassSegmentedControl].
class ReaderSettingsTabHeader extends StatelessWidget {
  const ReaderSettingsTabHeader({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _labels = ['Reading', 'Display', 'Controls'];

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    return GlassSegmentedControl(
      height: 52,
      borderRadius: 22,
      padding: EdgeInsets.zero,
      surfaceStyle: GlassSurfaceStyle.solid,
      backgroundColor: Colors.transparent,
      selectedColor: isDark ? const Color(0x2EFFFFFF) : const Color(0xF5FFFFFF),
      selectedIndex: selectedIndex,
      onSegmentSelected: onSelected,
      segments: [
        for (var i = 0; i < _labels.length; i++)
          GlassSegment(
            label: _labels[i],
            builder: (_, selected, _) {
              final fg = selected ? colors.labelPrimary : colors.labelSecondary;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18.5,
                    height: 18.5,
                    child: CustomPaint(
                      painter: ReaderTabIconPainter(index: i, color: fg),
                    ),
                  ),
                  const SizedBox(height: 3.5),
                  Text(
                    _labels[i],
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: -0.1,
                      color: fg,
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Airy frosted capsule selector backed by [GlassSegmentedControl] for custom
/// icon+label options (Direction, Page Layout, Pillarbox, Page Turn, Tap Zones).
class ReaderCapsuleSelector extends StatelessWidget {
  const ReaderCapsuleSelector({
    super.key,
    required this.count,
    required this.selectedIndex,
    required this.onSelected,
    required this.itemBuilder,
    this.height = 38,
    this.radius = 19,
    this.accessibilityLabels,
  });

  final int count;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget Function(int index, bool selected) itemBuilder;
  final double height;
  final double radius;
  final List<String>? accessibilityLabels;

  @override
  Widget build(BuildContext context) {
    final idx = selectedIndex.clamp(0, count - 1);
    return GlassSegmentedControl(
      height: height,
      borderRadius: radius,
      padding: const EdgeInsets.all(2.5),
      surfaceStyle: GlassSurfaceStyle.solid,
      selectedIndex: idx,
      onSegmentSelected: onSelected,
      segments: [
        for (var i = 0; i < count; i++)
          GlassSegment(
            label:
                accessibilityLabels != null && i < accessibilityLabels!.length
                ? accessibilityLabels![i]
                : 'Option ${i + 1}',
            builder: (_, selected, _) => itemBuilder(i, selected),
          ),
      ],
    );
  }
}

class ReaderSettingsQuietLabel extends StatelessWidget {
  const ReaderSettingsQuietLabel(this.text, {super.key, this.trailingValue});
  final String text;
  final String? trailingValue;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final colors = GlassTheme.colorsOf(context);
    final shadows = isDark
        ? const [Shadow(color: Color(0x66000000), blurRadius: 6)]
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: colors.labelPrimary.withValues(alpha: 0.85),
              shadows: shadows,
            ),
          ),
          if (trailingValue != null) ...[
            const Spacer(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: Text(
                trailingValue!,
                key: ValueKey(trailingValue),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
                  color: colors.labelSecondary,
                  shadows: shadows,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReaderSettingsQuietRow extends StatelessWidget {
  const ReaderSettingsQuietRow({
    super.key,
    required this.label,
    required this.trailing,
    this.enabled = true,
  });

  final String label;
  final Widget trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final colors = GlassTheme.colorsOf(context);
    return IgnorePointer(
      ignoring: !enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1.0 : 0.36,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.15,
                    color: colors.labelPrimary,
                    shadows: isDark
                        ? const [
                            Shadow(color: Color(0x66000000), blurRadius: 6),
                          ]
                        : null,
                  ),
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class ReaderSettingsSwitchRow extends StatelessWidget {
  const ReaderSettingsSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final colors = GlassTheme.colorsOf(context);
    return Semantics(
      toggled: enabled && value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.15,
                    color: enabled ? colors.labelPrimary : colors.labelTertiary,
                    shadows: (enabled && isDark)
                        ? const [
                            Shadow(color: Color(0x66000000), blurRadius: 6),
                          ]
                        : null,
                  ),
                ),
              ),
              GlassSwitch(
                value: enabled && value,
                width: 52,
                height: 26,
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReaderBackdropSwatchBar extends StatelessWidget {
  const ReaderBackdropSwatchBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ReaderBackdrop selected;
  final ValueChanged<ReaderBackdrop> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final accent = GlassTheme.colorsOf(context).accent;
    return _ReaderSwatchRow<ReaderBackdrop>(
      items: ReaderBackdrop.values,
      selected: selected,
      onSelected: onSelected,
      labelBuilder: (b) => b.label,
      ringColorBuilder: (b) => b == ReaderBackdrop.light
          ? accent
          : (isDark ? const Color(0xF2FFFFFF) : accent),
      swatchBuilder: (backdrop, innerR) =>
          _BackdropGlassSwatch(backdrop: backdrop, radius: innerR),
    );
  }
}

class _BackdropGlassSwatch extends StatelessWidget {
  const _BackdropGlassSwatch({required this.backdrop, required this.radius});

  final ReaderBackdrop backdrop;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = Color(backdrop.colorValue);
    final isLight = backdrop == ReaderBackdrop.light;
    final glassFill = base.withValues(alpha: isLight ? 0.88 : 0.80);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: BoxDecoration(color: glassFill)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.42, 0.78, 1.0],
                colors: isLight
                    ? const [
                        Color(0x88FFFFFF),
                        Color(0x18FFFFFF),
                        Color(0x00000000),
                        Color(0x20000000),
                      ]
                    : const [
                        Color(0x4AFFFFFF),
                        Color(0x12FFFFFF),
                        Color(0x00000000),
                        Color(0x26FFFFFF),
                      ],
              ),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: isLight
                    ? const Color(0x66FFFFFF)
                    : const Color(0x34FFFFFF),
                width: 0.75,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReaderFilterSwatchBar extends StatelessWidget {
  const ReaderFilterSwatchBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ReaderPageFilter selected;
  final ValueChanged<ReaderPageFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final accent = GlassTheme.colorsOf(context).accent;
    return _ReaderSwatchRow<ReaderPageFilter>(
      items: ReaderPageFilter.values,
      selected: selected,
      onSelected: onSelected,
      labelBuilder: (f) => f.label,
      ringColorBuilder: (f) => f == ReaderPageFilter.highContrast
          ? accent
          : (isDark ? const Color(0xF2FFFFFF) : accent),
      swatchBuilder: (filter, innerR) => ClipRRect(
        borderRadius: BorderRadius.circular(innerR),
        child: CustomPaint(
          painter: DiagonalFilterLozengePainter(filter: filter),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.44, 0.80, 1.0],
                colors: [
                  Color(0x52FFFFFF),
                  Color(0x10FFFFFF),
                  Color(0x00000000),
                  Color(0x22000000),
                ],
              ),
              borderRadius: BorderRadius.circular(innerR),
              border: Border.all(color: const Color(0x36FFFFFF), width: 0.75),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _ReaderSwatchRow<T> extends StatelessWidget {
  const _ReaderSwatchRow({
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.labelBuilder,
    required this.ringColorBuilder,
    required this.swatchBuilder,
  });

  final List<T> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T item) labelBuilder;
  final Color Function(T item) ringColorBuilder;
  final Widget Function(T item, double innerRadius) swatchBuilder;

  @override
  Widget build(BuildContext context) {
    final trackFill = GlassTheme.colorsOf(context).trackFill;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackFill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                selected: items[i] == selected,
                label: labelBuilder(items[i]),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(items[i]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: items[i] == selected
                            ? ringColorBuilder(items[i])
                            : Colors.transparent,
                        width: 1.8,
                      ),
                    ),
                    child: swatchBuilder(items[i], 14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
