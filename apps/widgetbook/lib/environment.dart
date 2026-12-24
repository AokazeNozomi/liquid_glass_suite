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

typedef Preferences = ({bool contrast, bool motion, bool bold, bool rtl});

class PreferencesAddon extends WidgetbookAddon<Preferences> {
  PreferencesAddon() : super(name: 'Accessibility');
  @override
  List<Field> get fields => [
    for (final key in [
      'High contrast',
      'Reduce motion',
      'Bold text',
      'Right to left',
    ])
      BooleanField(name: key, initialValue: false),
  ];
  @override
  Preferences valueFromQueryGroup(Map<String, String> group) => (
    contrast: valueOf<bool>('High contrast', group) ?? false,
    motion: valueOf<bool>('Reduce motion', group) ?? false,
    bold: valueOf<bool>('Bold text', group) ?? false,
    rtl: valueOf<bool>('Right to left', group) ?? false,
  );
  @override
  Widget buildUseCase(BuildContext context, Widget child, Preferences setting) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        highContrast: media.highContrast || setting.contrast,
        disableAnimations: media.disableAnimations || setting.motion,
        boldText: media.boldText || setting.bold,
      ),
      child: Directionality(
        textDirection: setting.rtl
            ? TextDirection.rtl
            : Directionality.of(context),
        child: child,
      ),
    );
  }
}
