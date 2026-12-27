import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_catalog/main.dart';
import 'package:glass_catalog/snapshot_manifest.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const filter = String.fromEnvironment('FILTER');
  const themesEnv = String.fromEnvironment(
    'THEMES',
    defaultValue: 'Light,Dark',
  );

  final themes = themesEnv
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();
  final cases = snapshotUseCases(filter: filter.isEmpty ? null : filter);

  testWidgets('capture native GPU catalog snapshots', (tester) async {
    await GlassRuntime.precache();
    final isMobile = Platform.isIOS || Platform.isAndroid;
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
    }

    final captureKey = GlobalKey();
    final snapshots = <String, String>{};
    final scenarios = <Map<String, String>>[];

    for (final scenario in cases) {
      for (final theme in themes) {
        final stem = snapshotFileStem(scenario.path, theme);
        await tester.pumpWidget(
          RepaintBoundary(
            key: captureKey,
            child: Catalog(
              key: ValueKey(stem),
              initialRoute: catalogPreviewRoute(scenario.path, theme),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();

        if (isMobile) {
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

    final renderer = GlassRuntime.isNativeGpuReady
        ? 'Native · Flutter GPU'
        : 'FakeGlass · fallback';
    binding.reportData = {
      'snapshots': snapshots,
      'metadata': {
        'renderer': renderer,
        'platform': Platform.operatingSystem,
        'scenarios': scenarios,
      },
    };
  });
}
