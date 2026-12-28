import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_catalog/environment.dart';
import 'package:glass_catalog/main.dart';
import 'package:glass_catalog/main.directories.g.dart';
import 'package:glass_catalog/snapshot_manifest.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

const List<String> _benchmarkPaths = [
  'controls/glassbutton/styles',
  'controls/glassswitch/on',
  'controls/glassslider/volume',
  'presentations/glasscontextmenu/long-press',
  'navigation/glasstabbar/tabs',
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const filter = String.fromEnvironment('FILTER');
  const themesEnv = String.fromEnvironment(
    'THEMES',
    defaultValue: 'Light,Dark',
  );
  const benchmark = bool.fromEnvironment('BENCHMARK', defaultValue: false);

  final themes = themesEnv
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();
  final cases = benchmark
      ? _resolveBenchmarkCases(filter: filter.isEmpty ? null : filter)
      : snapshotUseCases(filter: filter.isEmpty ? null : filter);

  testWidgets('capture native GPU catalog snapshots', (tester) async {
    await GlassRuntime.precache();
    final isMobile = Platform.isIOS || Platform.isAndroid;
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }

    final captureKey = GlobalKey();
    final snapshots = <String, String>{};
    final snapshotFiles = <String, String>{};
    final iosTempDir = Platform.isIOS
        ? Directory.systemTemp.createTempSync('lg_snapshots_')
        : null;
    final scenarios = <Map<String, String>>[];

    try {
      for (final scenario in cases) {
        for (final theme in themes) {
          final stem = snapshotFileStem(scenario.path, theme);
          await tester.pumpWidget(
            RepaintBoundary(
              key: captureKey,
              child: benchmark
                  ? _buildBenchmarkStage(
                      key: ValueKey(stem),
                      scenario: scenario,
                      theme: theme,
                    )
                  : Catalog(
                      key: ValueKey(stem),
                      initialRoute: catalogPreviewRoute(scenario.path, theme),
                    ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump();

          if (benchmark &&
              scenario.path == 'presentations/glasscontextmenu/long-press') {
            await tester.longPress(find.text('Touch and hold'));
            for (var i = 0; i < 12; i++) {
              await tester.pump(const Duration(milliseconds: 80));
            }
            await tester.pump();
          }

          if (Platform.isIOS) {
            final bytes = await binding.takeScreenshot(stem);
            binding.reportData?.remove('screenshots');
            final outFile = File('${iosTempDir!.path}/$stem.png');
            outFile.writeAsBytesSync(bytes);
            snapshotFiles[stem] = outFile.path;
          } else if (isMobile) {
            await binding.takeScreenshot(stem);
          } else {
            final boundary =
                captureKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final dpr = View.of(captureKey.currentContext!).devicePixelRatio;
            final image = await boundary.toImage(pixelRatio: dpr);
            try {
              final byteData = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              if (byteData != null) {
                snapshots[stem] = base64Encode(byteData.buffer.asUint8List());
              }
            } finally {
              image.dispose();
            }
          }

          scenarios.add({'stem': stem, 'path': scenario.path, 'theme': theme});
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
      }
    } catch (_) {
      if (iosTempDir != null && iosTempDir.existsSync()) {
        iosTempDir.deleteSync(recursive: true);
      }
      rethrow;
    }

    final renderer = GlassRuntime.isNativeGpuReady
        ? 'Native · Flutter GPU'
        : 'FakeGlass · fallback';
    binding.reportData = {
      if (!Platform.isIOS) ...?binding.reportData,
      'snapshots': snapshots,
      'snapshotFiles': snapshotFiles,
      'metadata': {
        'renderer': renderer,
        'platform': Platform.operatingSystem,
        'scenarios': scenarios,
      },
    };
  });
}

List<WidgetbookUseCase> _resolveBenchmarkCases({String? filter}) {
  final needle = filter?.trim().toLowerCase() ?? '';
  final root = WidgetbookRoot(children: directories);
  final byPath = <String, WidgetbookUseCase>{
    for (final useCase in root.leaves.whereType<WidgetbookUseCase>())
      useCase.path: useCase,
  };
  return [
    for (final path in _benchmarkPaths)
      if (byPath[path] case final useCase?
          when needle.isEmpty || path.toLowerCase().contains(needle))
        useCase,
  ];
}

Widget _buildBenchmarkStage({
  required Key key,
  required WidgetbookUseCase scenario,
  required String theme,
}) {
  final isDark = theme.toLowerCase() == 'dark';
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final stageWidget = scenario.path == 'navigation/glasstabbar/tabs'
      ? Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 21),
            child: Builder(builder: scenario.builder),
          ),
        )
      : Center(child: Builder(builder: scenario.builder));

  return MaterialApp(
    key: key,
    debugShowCheckedModeBanner: false,
    theme: isDark ? ThemeData.dark() : ThemeData.light(),
    home: CupertinoTheme(
      data: CupertinoThemeData(brightness: brightness),
      child: GlassTheme(
        data: GlassThemeData(brightness: brightness),
        child: Material(
          type: MaterialType.transparency,
          child: Builder(
            builder: (context) => BackgroundAddon().buildUseCase(
              context,
              stageWidget,
              Backdrop.spectrum,
            ),
          ),
        ),
      ),
    ),
  );
}
