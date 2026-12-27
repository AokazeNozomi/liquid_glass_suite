import 'package:flutter_test/flutter_test.dart';
import 'package:glass_catalog/main.dart';
import 'package:glass_catalog/main.directories.g.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

void main() {
  tearDown(() => GlassRuntime.resetForTesting());

  testWidgets('Favorite toggles its icon and accessible action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Catalog(
        initialRoute: '/?path=controls/glassiconbutton/favorite&preview',
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Remove from favorites'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    expect(find.bySemanticsLabel('Add to favorites'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.bySemanticsLabel('Remove from favorites'), findsOneWidget);
  });

  testWidgets(
    'CatalogStage reports truthful runtime and Reduce Transparency status',
    (tester) async {
      GlassRuntime.resetForTesting(backend: GlassRenderBackend.fakeGlass);
      await tester.pumpWidget(
        const MaterialApp(
          home: GlassTheme(
            data: GlassThemeData(),
            child: CatalogStage(child: Text('Preview')),
          ),
        ),
      );
      expect(find.text('FakeGlass · fallback'), findsOneWidget);

      GlassRuntime.resetForTesting(backend: GlassRenderBackend.nativeGpu);
      await tester.pumpWidget(
        const MaterialApp(
          home: GlassTheme(
            data: GlassThemeData(),
            child: CatalogStage(child: Text('Preview')),
          ),
        ),
      );
      expect(find.text('Native · Flutter GPU'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: GlassTheme(
            data: GlassThemeData(reduceTransparency: true),
            child: CatalogStage(child: Text('Preview')),
          ),
        ),
      );
      expect(find.text('Opaque · Reduce Transparency'), findsOneWidget);
    },
  );

  testWidgets('Switch fixture keeps interactive state in a StatefulWidget', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Catalog(
        initialRoute:
            '/?path=controls/glassswitch/off&theme=name:Light&preview',
      ),
    );
    await tester.pump();
    expect(tester.widget<GlassSwitch>(find.byType(GlassSwitch)).value, isFalse);

    await tester.tap(find.byType(GlassSwitch));
    await tester.pumpAndSettle();
    expect(tester.widget<GlassSwitch>(find.byType(GlassSwitch)).value, isTrue);
  });

  final root = WidgetbookRoot(children: directories);
  for (final scenario in root.leaves.whereType<WidgetbookUseCase>()) {
    final path = scenario.path;
    for (final theme in ['Light', 'Dark']) {
      testWidgets('$path $theme', (tester) async {
        await tester.pumpWidget(
          Catalog(initialRoute: '/?path=$path&theme=name:$theme&preview'),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(CatalogStage), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
