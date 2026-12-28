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

    testWidgets(
      'lifts above software keyboard viewInsets and clamps height to visible viewport',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);

        double? innerViewInsetBottom;
        await tester.pumpWidget(
          wrapCupertinoApp(
            Builder(
              builder: (context) => GlassButton(
                label: 'Open Keyboard Sheet',
                onTap: () => GlassModalSheet.show<void>(
                  context: context,
                  detent: GlassSheetDetent.large,
                  builder: (sheetCtx) {
                    innerViewInsetBottom = MediaQuery.viewInsetsOf(sheetCtx)
                        .bottom;
                    return const SizedBox(
                      height: 600,
                      child: Center(child: Text('Form Body')),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Keyboard Sheet'));
        await tester.pumpAndSettle();

        final sheetRect = tester.getRect(find.byType(GlassModalSheet));
        expect(sheetRect.bottom, lessThanOrEqualTo(400));
        expect(sheetRect.top, greaterThanOrEqualTo(0));
        expect(innerViewInsetBottom, 0.0);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
