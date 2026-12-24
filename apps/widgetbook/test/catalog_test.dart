import 'package:flutter_test/flutter_test.dart';
import 'package:glass_catalog/main.dart';
import 'package:glass_catalog/main.directories.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

void main() {
  final root = WidgetbookRoot(children: directories);
  for (final scenario in root.leaves.whereType<WidgetbookUseCase>()) {
    final path = scenario.path;
    for (final theme in ["Light", "Dark"]) {
      testWidgets("$path $theme", (tester) async {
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
