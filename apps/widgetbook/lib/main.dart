import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

import 'main.directories.g.dart';
import 'environment.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlass.precache();
  runApp(const Catalog());
}

@book.App(
  cloudAddonsConfigs: {
    'Light': [book.ThemeAddonConfig('Light')],
    'Dark': [book.ThemeAddonConfig('Dark')],
  },
)
class Catalog extends StatelessWidget {
  const Catalog({super.key, this.initialRoute = "/"});
  final String initialRoute;
  @override
  Widget build(BuildContext context) => Widgetbook.material(
    directories: directories,
    initialRoute: initialRoute,
    enableLeafComponents: false,
    appBuilder: (_, child) =>
        MaterialApp(debugShowCheckedModeBanner: false, home: child),
    addons: [
      ViewportAddon(Viewports.all),
      ThemeAddon<ThemeData>(
        themeBuilder: (_, theme, child) => Theme(data: theme, child: child),
        themes: [
          WidgetbookTheme(name: 'Light', data: ThemeData.light()),
          WidgetbookTheme(name: 'Dark', data: ThemeData.dark()),
        ],
      ),
      TextScaleAddon(),
      BackgroundAddon(),
      PreferencesAddon(),
      BuilderAddon(
        name: 'Glass',
        builder: (context, child) => CatalogStage(child: child),
      ),
    ],
  );
}

class CatalogStage extends StatelessWidget {
  const CatalogStage({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final fallback =
        MediaQuery.highContrastOf(context) ||
        kIsWeb ||
        !ui.ImageFilter.isShaderFilterSupported;
    return GlassTheme(
      data: const GlassThemeData(),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: child,
                ),
              ),
            ),
            ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Text(
                  fallback
                      ? 'FakeGlass · fallback'
                      : 'Native · shader filters supported',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
