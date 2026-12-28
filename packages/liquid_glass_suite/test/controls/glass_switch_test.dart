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

    testWidgets('uses calibrated iOS 27.2 track and thumb dimensions', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapApp(const GlassSwitch(value: true, onChanged: _noop)),
      );
      final sw = tester.getSize(find.byType(GlassSwitch));
      final thumb = tester.getSize(find.byType(GlassLensThumb));
      expect(sw.width, 63.0);
      expect(sw.height, 28.0);
      expect(thumb.width, closeTo(37.0, 1.0));
    });

    testWidgets(
      'reverts without committing or firing feedback on post-accept PointerCancelEvent',
      (tester) async {
        var value = false;
        final calls = <bool>[];
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) => GlassSwitch(
                value: value,
                onChanged: (next) {
                  calls.add(next);
                  setState(() => value = next);
                },
              ),
            ),
            feedback: feedback,
          ),
        );

        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassSwitch)),
        );
        await gesture.moveBy(const Offset(24, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(30, 0));
        await tester.pump();
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          greaterThan(initialLeft + 10),
        );
        await gesture.cancel();
        await tester.pumpAndSettle();
        expect(value, isFalse);
        expect(calls, isEmpty);
        expect(feedback.events, isEmpty);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );
      },
    );
  });
}

void _noop(bool _) {}
