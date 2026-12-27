import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_catalog/main.dart';
import 'package:glass_catalog/snapshot_manifest.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_comparator.dart';

void main() {
  final previous = goldenFileComparator;
  final basedir = previous is LocalFileComparator
      ? previous.basedir
      : Uri.directory('${Directory.current.path}/test');
  goldenFileComparator = TolerantGoldenFileComparator(
    basedir.resolve('golden_test.dart'),
  );

  setUp(() {
    GlassRuntime.resetForTesting(backend: GlassRenderBackend.fakeGlass);
  });

  tearDown(() {
    GlassRuntime.resetForTesting(backend: GlassRenderBackend.fakeGlass);
  });

  for (final scenario in snapshotUseCases()) {
    for (final theme in snapshotThemes) {
      final stem = snapshotFileStem(scenario.path, theme);
      testWidgets('golden ${scenario.path} $theme', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        try {
          tester.view.physicalSize = const Size(800, 600);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            Catalog(
              key: ValueKey(stem),
              initialRoute: catalogPreviewRoute(scenario.path, theme),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));

          await expectLater(
            find.byType(CatalogStage),
            matchesGoldenFile('goldens/$stem.png'),
          );

          await tester.pumpWidget(const SizedBox());
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  }
}
