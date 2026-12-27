import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassModalSheet', () {
    testWidgets('forces solid inherited surface style and dismisses by drag', (
      tester,
    ) async {
      GlassSurfaceStyle? captured;
      await tester.pumpWidget(
        wrapApp(
          Builder(
            builder: (context) => GlassButton(
              label: 'Show Sheet',
              onTap: () => GlassModalSheet.show<void>(
                context: context,
                detent: GlassSheetDetent.fitted,
                borderRadius: 34,
                builder: (sheetCtx) {
                  captured = InheritedGlassSurfaceStyle.of(sheetCtx);
                  return const SizedBox(
                    height: 180,
                    child: Center(child: Text('Sheet Body')),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Sheet'));
      await tester.pumpAndSettle();
      expect(find.text('Sheet Body'), findsOneWidget);
      expect(captured, GlassSurfaceStyle.solid);

      await tester.drag(find.text('Sheet Body'), const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(find.text('Sheet Body'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
