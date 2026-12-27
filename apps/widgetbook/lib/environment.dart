import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

enum Backdrop { spectrum, grid, paper, ink }

class BackgroundAddon extends WidgetbookAddon<Backdrop> {
  BackgroundAddon() : super(name: 'Background');
  @override
  List<Field> get fields => [
    ObjectDropdownField<Backdrop>(
      name: 'scene',
      values: Backdrop.values,
      initialValue: Backdrop.spectrum,
      labelBuilder: (scene) => scene.name,
    ),
  ];
  @override
  Backdrop valueFromQueryGroup(Map<String, String> group) =>
      valueOf('scene', group)!;
  @override
  Widget buildUseCase(BuildContext context, Widget child, Backdrop setting) =>
      DecoratedBox(
        decoration: switch (setting) {
          Backdrop.spectrum => const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xff234485),
                Color(0xff72caca),
                Color(0xffffbf87),
                Color(0xffa15585),
              ],
            ),
          ),
          Backdrop.grid => const BoxDecoration(color: Color(0xff8998ac)),
          Backdrop.paper => const BoxDecoration(color: Colors.white),
          Backdrop.ink => const BoxDecoration(color: Colors.black),
        },
        child: setting == Backdrop.grid
            ? GridPaper(interval: 80, child: child)
            : child,
      );
}

typedef GlassMaterialSetting = ({
  GlassOpticalProfile profile,
  double tintAmount,
});

class GlassMaterialAddon extends WidgetbookAddon<GlassMaterialSetting> {
  GlassMaterialAddon() : super(name: 'Material');

  @override
  List<Field> get fields => [
    ObjectDropdownField<GlassOpticalProfile>(
      name: 'profile',
      values: GlassOpticalProfile.values,
      initialValue: GlassOpticalProfile.regular,
      labelBuilder: (profile) => profile.name,
    ),
    DoubleSliderField(
      name: 'tintAmount',
      initialValue: 0.0,
      min: 0.0,
      max: 1.0,
      divisions: 10,
    ),
  ];

  @override
  GlassMaterialSetting valueFromQueryGroup(Map<String, String> group) => (
    profile: valueOf<GlassOpticalProfile>('profile', group) ??
        GlassOpticalProfile.regular,
    tintAmount: valueOf<double>('tintAmount', group) ?? 0.0,
  );

  @override
  Widget buildUseCase(
    BuildContext context,
    Widget child,
    GlassMaterialSetting setting,
  ) => GlassTheme(
    data: GlassTheme.of(context).copyWith(
      profile: setting.profile,
      tintAmount: setting.tintAmount,
    ),
    child: child,
  );
}

typedef Preferences = ({
  bool reduceTransparency,
  bool contrast,
  bool motion,
  bool bold,
  bool rtl,
});

class PreferencesAddon extends WidgetbookAddon<Preferences> {
  PreferencesAddon() : super(name: 'Accessibility');
  @override
  List<Field> get fields => [
    for (final key in [
      'Reduce transparency',
      'High contrast',
      'Reduce motion',
      'Bold text',
      'Right to left',
    ])
      BooleanField(name: key, initialValue: false),
  ];
  @override
  Preferences valueFromQueryGroup(Map<String, String> group) => (
    reduceTransparency: valueOf<bool>('Reduce transparency', group) ?? false,
    contrast: valueOf<bool>('High contrast', group) ?? false,
    motion: valueOf<bool>('Reduce motion', group) ?? false,
    bold: valueOf<bool>('Bold text', group) ?? false,
    rtl: valueOf<bool>('Right to left', group) ?? false,
  );
  @override
  Widget buildUseCase(BuildContext context, Widget child, Preferences setting) {
    final media = MediaQuery.of(context);
    final highContrast = media.highContrast || setting.contrast;
    final reduceMotion =
        media.reduceMotion || media.disableAnimations || setting.motion;
    final currentGlass = GlassTheme.of(context);
    return MediaQuery(
      data: media.copyWith(
        highContrast: highContrast,
        reduceMotion: reduceMotion,
        disableAnimations: reduceMotion,
        boldText: media.boldText || setting.bold,
      ),
      child: GlassTheme(
        data: currentGlass.copyWith(
          reduceTransparency: setting.reduceTransparency,
          highContrast: highContrast,
          reduceMotion: reduceMotion,
        ),
        child: Directionality(
          textDirection: setting.rtl
              ? TextDirection.rtl
              : Directionality.of(context),
          child: child,
        ),
      ),
    );
  }
}

/// Exposes the full stage area bounds so [CatalogFullBleed] widgets can opt out
/// of the centered `800pt` catalog constraint.
class CatalogStageBounds extends InheritedWidget {
  const CatalogStageBounds({
    super.key,
    required this.constraints,
    required super.child,
  });

  final BoxConstraints constraints;

  static BoxConstraints? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<CatalogStageBounds>()
      ?.constraints;

  @override
  bool updateShouldNotify(CatalogStageBounds oldWidget) =>
      constraints != oldWidget.constraints;
}

/// Expands a full-screen component preview (e.g. tab bars, nav bars, sheets)
/// to the full catalog stage area instead of the centered `800pt` constraint.
class CatalogFullBleed extends StatelessWidget {
  const CatalogFullBleed({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bounds = CatalogStageBounds.maybeOf(context);
    if (bounds == null) return child;
    return OverflowBox(
      minWidth: bounds.maxWidth,
      maxWidth: bounds.maxWidth,
      minHeight: bounds.maxHeight,
      maxHeight: bounds.maxHeight,
      child: child,
    );
  }
}
