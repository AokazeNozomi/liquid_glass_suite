import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

import 'main.directories.g.dart';
import 'environment.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GlassRuntime.precache();
  runApp(const Catalog());
}

@book.App(
  cloudAddonsConfigs: {
    'Light': [book.ThemeAddonConfig('Light')],
    'Dark': [book.ThemeAddonConfig('Dark')],
  },
)
class Catalog extends StatelessWidget {
  const Catalog({super.key, this.initialRoute = '/'});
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
        themeBuilder: (_, theme, child) => Theme(
          data: theme,
          child: CupertinoTheme(
            data: CupertinoThemeData(brightness: theme.brightness),
            child: GlassTheme(
              data: GlassThemeData(brightness: theme.brightness),
              child: child,
            ),
          ),
        ),
        themes: [
          WidgetbookTheme(name: 'Light', data: ThemeData.light()),
          WidgetbookTheme(name: 'Dark', data: ThemeData.dark()),
        ],
      ),
      TextScaleAddon(),
      BackgroundAddon(),
      GlassMaterialAddon(),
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
    final reduceTransparency = GlassTheme.reduceTransparencyOf(context);
    final statusLabel = reduceTransparency
        ? 'Opaque · Reduce Transparency'
        : GlassRuntime.isNativeGpuReady
        ? 'Native · Flutter GPU'
        : 'FakeGlass · fallback';

    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => CatalogStageBounds(
                constraints: constraints,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                statusLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
