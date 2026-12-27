import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassSwitch', () {
    testWidgets('toggles on tap and horizontal drag with feedback', (
      tester,
    ) async {
      var value = false;
      final feedback = RecordingGlassFeedback();
      await tester.pumpWidget(
        wrapApp(
          StatefulBuilder(
            builder: (context, setState) => GlassSwitch(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
          feedback: feedback,
        ),
      );

      await tester.tap(find.byType(GlassSwitch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(feedback.events, [GlassFeedbackKind.toggle]);

      await tester.drag(find.byType(GlassSwitch), const Offset(-45, 0));
      await tester.pumpAndSettle();
      expect(value, isFalse);
      expect(feedback.events, [
        GlassFeedbackKind.toggle,
        GlassFeedbackKind.toggle,
      ]);
    });

    testWidgets(
      'mirrors drag direction in RTL and avoids Opacity when disabled',
      (tester) async {
        var value = false;
        await tester.pumpWidget(
          wrapApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: StatefulBuilder(
                builder: (context, setState) => GlassSwitch(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
            ),
          ),
        );

        final rect = tester.getRect(find.byType(GlassSwitch));
        final initialThumb = tester.getRect(find.byType(GlassLensThumb));
        expect(initialThumb.center.dx, greaterThan(rect.center.dx));

        await tester.drag(find.byType(GlassSwitch), const Offset(-45, 0));
        await tester.pumpAndSettle();
        expect(value, isTrue);

        await tester.drag(find.byType(GlassSwitch), const Offset(45, 0));
        await tester.pumpAndSettle();
        expect(value, isFalse);

        await tester.pumpWidget(
          wrapApp(const GlassSwitch(value: true, onChanged: null)),
        );
        expect(find.byType(Opacity), findsNothing);
      },
    );
  });
}
